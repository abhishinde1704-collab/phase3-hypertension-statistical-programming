/*=========================================================
 Study ID : HTN101-301
 Dataset  : ADSL
 Purpose  : Subject-Level Analysis Dataset
 Input    : SDTM.DM, SDTM.DS, SDTM.EX
 Output   : ADAM.ADSL
=========================================================*/

/*---------------------------------------------------------
 1. Prepare DM
---------------------------------------------------------*/

proc sort data=sdtm.dm
          out=dm_sorted (drop=DOMAIN);
    by USUBJID;
run;

/* Convert DM dates and derive basic subject variables */

data dm_adsl;
    set dm_sorted;
    length DOMAIN $4. RFSTDTC $19. RFENDTC $19.;

     /* Domain */
     DOMAIN = "ADSL";
     
    /* Planned treatment */
    if upcase(strip(ARMCD)) = "HTN101" then do;
        TRT01PN = 1;
        TRT01P  = "HTN-101 50 MG";
    end;
    
    else if upcase(strip(ARMCD)) = "PBO" then do;
        TRT01PN = 2;
        TRT01P  = "PLACEBO";
    end;

    /* Actual treatment */
    if upcase(strip(ACTARMCD)) = "HTN101" then do;
        TRT01AN = 1;
        TRT01A  = "HTN-101 50 MG";
    end;
    
    else if upcase(strip(ACTARMCD)) = "PBO" then do;
        TRT01AN = 2;
        TRT01A  = "PLACEBO";
    end;
   
     /* ITTFL */
    if not missing(USUBJID) then ITTFL = "Y";
    else ITTFL = "N";
    
    /* Convert ISO dates to SAS dates */
    RFSTDTC = strip(RFSTDTC);
    RFENDTC = strip(RFENDTC);
    
    
    keep STUDYID USUBJID SUBJID DOMAIN SITEID COUNTRY AGE AGEU
         SEX RACE ETHNIC ARM ARMCD ACTARM ACTARMCD TRT01P TRT01PN 
         TRT01A TRT01AN ITTFL RFSTDTC RFENDTC;
run;

/*---------------------------------------------------------
 2. Prepare EX - treatment exposure
---------------------------------------------------------*/
data ex_adsl1;
    set sdtm.ex;

    EXSTDT = input(substr(strip(EXSTDTC),1,10), yymmdd10.);
    EXENDT = input(substr(strip(EXENDTC),1,10), yymmdd10.);

    format EXSTDT EXENDT date9.;
    KEEP USUBJID EXSTDT EXENDT;
run;

/* Summarize exposure to one record per subject */
proc sql;
   create table ex_adsl2 as
   select USUBJID,
          min(EXSTDT) as TRTSDT format=date9.,
          max(EXENDT) as TRTEDT format=date9.,
          calculated TRTEDT - calculated TRTSDT + 1
              as TRTDURD
   from ex_adsl1
   where not missing(EXSTDT)
   group by USUBJID;
quit;

/* Derive Safety Population Flag */
proc sql;
   create table ex_adsl3 as
   select USUBJID,
   case when max(EXDOSE > 0) = 1 then "Y"
   else "N"
   end as SAFFL length = 1
   from sdtm.ex
   group by USUBJID;
quit;

proc sort data=ex_adsl2;
    by USUBJID;
run;

proc sort data=ex_adsl3;
    by USUBJID;
run;

data ex_adsl;
    merge ex_adsl2 ex_adsl3;
    by USUBJID;
run;

/*---------------------------------------------------------
 3. Prepare DS - disposition
---------------------------------------------------------*/

data ds_adsl1;
    set sdtm.ds;
    length EOSSTT $20 DCSREAS $40; /* Added DCSREAS */

    /* Use disposition events only */
    if upcase(strip(DSCAT)) = "DISPOSITION EVENT";
    DS_DATE = input(substr(strip(DSSTDTC),1,10), yymmdd10.);

    /* Derive disposition status and reason */
    if upcase(strip(DSDECOD)) = "COMPLETED" then do;
      EOSSTT   = "COMPLETED";
      COMPLFL  = "Y";
      DCSREAS  = ""; /* No reason if completed */
    end;
    else do;
      /* If not completed, the subject is discontinued/ongoing */
      EOSSTT   = "DISCONTINUED";
      COMPLFL  = "N";
      
      /* Pull the reason. If DSREASND is missing (e.g., P21 collapsed it), 
         we pull from DSDECOD or DSTERM as a fallback */
      if not missing(DSREASND) then DCSREAS = strip(DSREASND);
      else if upcase(strip(DSDECOD)) ne "COMPLETED" then DCSREAS = strip(DSDECOD);
      else DCSREAS = strip(DSTERM);
    end;
    
    format DS_DATE date9.;
    keep USUBJID DS_DATE EOSSTT COMPLFL DCSREAS;
run;

/* Keep final disposition record per subject */

data ds_adsl;
    set ds_adsl1;
    by USUBJID;
    if last.USUBJID;
    EOSDT = DS_DATE;

    keep USUBJID EOSDT EOSSTT COMPLFL DCSREAS;
run;

/*---------------------------------------------------------
 4. Prepare VS - Vital Sign
---------------------------------------------------------*/
proc sql;
    create table vs_adsl as
    select USUBJID,

           max(case
               when VSTESTCD = 'SYSBP' and VSBLFL = 'Y'
               then VSSTRESN
               end) as BASESBP,

           max(case
               when VSTESTCD = 'DIABP' and VSBLFL = 'Y'
               then VSSTRESN
               end) as BASEDBP

    from sdtm.vs
    group by USUBJID;
quit;

/*---------------------------------------------------------
 4. Merge DM + EX + DS
---------------------------------------------------------*/

proc sort data=dm_adsl;
    by USUBJID;
run;

proc sort data=ex_adsl;
    by USUBJID;
run;

proc sort data=ds_adsl;
    by USUBJID;
run;

proc sort data=vs_adsl;
    by USUBJID;
run;

data adsl;
    merge dm_adsl (in=a)
          ex_adsl
          ds_adsl
          vs_adsl;
    by USUBJID;

    if a;

    /* Safety Population Flag */
    if missing(SAFFL) then SAFFL="N";

    /* Per-Protocol Population Flag */
    if ITTFL = "Y"
       and SAFFL = "Y"
       and strip(upcase(ARMCD)) = strip(upcase(ACTARMCD))   /* no wrong-treatment assignment */
       and HAS_MAJ_DV ne "Y"                                 /* no major protocol deviation   */
       and (missing(TRTDURD) or TRTDURD >= 7)                /* example min exposure rule     */
    then PPROTFL = "Y";
    else PPROTFL = "N";
    drop HAS_MAJ_DV;
run;

/*---------------------------------------------------------
 5. Final dataset
---------------------------------------------------------*/
data Adam.adsl (label='Subject-Level Analysis Dataset');

  retain STUDYID USUBJID SUBJID DOMAIN SITEID COUNTRY AGE AGEU SEX 
       RACE ETHNIC ARM ARMCD ACTARM ACTARMCD TRT01P TRT01PN TRT01A 
       TRT01AN TRTSDT TRTEDT TRTDURD RFSTDTC RFENDTC EOSDT EOSSTT 
       ITTFL SAFFL PPROTFL COMPLFL DCSREAS BASESBP BASEDBP ;
       
set adsl;

    /* Analysis population flags */
    label     
        TRT01P   = "Planned Treatment for Period 01"
        TRT01PN  = "Planned Treatment for Period 01 (N)"
        TRT01A   = "Actual Treatment for Period 01"
        TRT01AN  = "Actual Treatment for Period 01 (N)"
        TRTSDT   = "Date of First Exposure to Treatment"
        TRTEDT   = "Date of Last Exposure to Treatment"
        TRTDURD  = "Total Treatment Duration (Days)"
        RFSTDTC  = "Subject Reference Start Date/Time"
        RFENDTC  = "Subject Reference End Date/Time"
        EOSDT    = "End of Study Date"
        EOSSTT   = "End of Study Status"
        ITTFL    = "Intent-To-Treat Population Flag" 
        SAFFL    = "Safety Population Flag"
        PPROTFL  = "Per-Protocol Population Flag"
        COMPLFL  = "Completers Population Flag"
        DCSREAS  = "Reason for Discontinuation from Study"
        BASESBP  = "Baseline Systolic Blood Pressure"
        BASEDBP  = "Baseline Diastolic Blood Pressure";

    format
        TRTSDT
        TRTEDT
        EOSDT date9. ;
    
    KEEP
       STUDYID USUBJID SUBJID DOMAIN SITEID COUNTRY AGE AGEU SEX 
       RACE ETHNIC ARM ARMCD ACTARM ACTARMCD TRT01P TRT01PN TRT01A 
       TRT01AN TRTSDT TRTEDT TRTDURD RFSTDTC RFENDTC EOSDT EOSSTT 
       ITTFL SAFFL PPROTFL COMPLFL DCSREAS BASESBP BASEDBP;
       
run;
