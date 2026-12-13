/*=========================================================
 Study ID : HTN101-301
 Dataset  : ADAE
 Purpose  : Adverse Events Analysis Dataset
 Input    : SDTM.AE, ADAM.ADSL
 Output   : ADAM.ADAE
=========================================================*/

/*---------------------------------------------------------
 1. Prepare ADSL
---------------------------------------------------------*/
Proc Sort data=adam.adsl out=adsl_sorted;
   by USUBJID;
run;

/*---------------------------------------------------------
 2. Prepare AE
---------------------------------------------------------*/
data ae_adam1;
   set sdtm.ae;

   /* Convert ISO dates into SAS dates */
  ASTDT = input(substr(strip(AESTDTC),1,10), yymmdd10.);
  
  if not missing(AEENDTC) then
     AENDT = input(substr(strip(AEENDTC),1,10), yymmdd10.);
  else AENDT = .;
  
  
  format ASTDT AENDT date9.;
  
  keep STUDYID USUBJID AESEQ AETERM AEDECOD AEBODSYS AESEV
       AESER AEACN AEOUT AEREL AESTDTC AEENDTC ASTDT AENDT;
run;       

/* Sorting AE */
proc sort data=ae_adam1;
    by USUBJID;
run;

/*---------------------------------------------------------
 3. Merge AE with ADSL
---------------------------------------------------------*/
data ae_adam2;
  merge ae_adam1(in=a)
        adsl_sorted(keep= USUBJID SUBJID SITEID AGE AGEU SEX 
                          RACE ETHNIC TRT01P TRT01PN TRT01A
                          TRT01AN TRTSDT TRTEDT SAFFL);
  by USUBJID;
  if a;
run;

/*---------------------------------------------------------
 4. Derive Analysis Study Days
---------------------------------------------------------*/
data ae_adam3;
   set ae_adam2;
   
   /* Analysis Start Relative Day */
  if not missing(ASTDT) and not missing(TRTSDT) then do;
     if ASTDT >= TRTSDT then ASTDY = ASTDT - TRTSDT + 1;
     else ASTDY = ASTDT - TRTSDT;
  end;
  
  /* Analysis End Relative Day */
 if not missing(AENDT) and not missing(TRTSDT) then do;
    if AENDT >= TRTSDT then AENDY = AENDT - TRTSDT + 1;
    else AENDY = AENDT - TRTSDT;
 end;
run;

/*---------------------------------------------------------
 5. Derive Treatment Emergent Flag
---------------------------------------------------------*/
%let POSTTRT_DAYS = 30;

data ae_adam4;
    set ae_adam3;
    length TRTEMFL $1;

    if not missing(ASTDT) and not missing(TRTSDT) then do;
        if ASTDT >= TRTSDT and (missing(TRTEDT) or
           ASTDT <= TRTEDT + &POSTTRT_DAYS) then TRTEMFL = "Y";
        else TRTEMFL = "";
    end;
        else TRTEMFL = "";
run;

/*---------------------------------------------------------
 7. Final ADAE Dataset
---------------------------------------------------------*/
data adam.adae (label="ADVERSE EVENTS ANALYSIS DATASET");

    retain STUDYID USUBJID SUBJID SITEID AGE AGEU SEX RACE
           ETHNIC TRT01P TRT01PN TRT01A TRT01AN SAFFL TRTSDT 
           TRTEDT AESEQ AETERM AEDECOD AEBODSYS AESEV AESER
           AEACN AEOUT AEREL AESTDTC AEENDTC ASTDT AENDT 
           ASTDY AENDY TRTEMFL;
           
    set ae_adam4;

    label
        AESEQ   = "Sequence Number"
        AETERM  = "Reported Term for the Adverse Event"
        AEDECOD = "Dictionary-Derived Term"
        AEBODSYS= "Body System or Organ Class"
        AESEV   = "Severity/Intensity"
        AESER   = "Serious Event"
        AEACN   = "Action Taken with Study Treatment"
        AEOUT   = "Outcome of Adverse Event"
        AEREL   = "Causality"
        ASTDT   = "Analysis Start Date"
        AENDT   = "Analysis End Date"
        ASTDY   = "Analysis Start Relative Day"
        AENDY   = "Analysis End Relative Day"
        TRTEMFL = "Treatment Emergent Analysis Flag";

    format ASTDT AENDT date9.;

    keep STUDYID USUBJID SUBJID SITEID AGE AGEU SEX RACE
         ETHNIC TRT01P TRT01PN TRT01A TRT01AN SAFFL TRTSDT 
         TRTEDT AESEQ AETERM AEDECOD AEBODSYS AESEV AESER
         AEACN AEOUT AEREL AESTDTC AEENDTC ASTDT AENDT 
         ASTDY AENDY TRTEMFL;
run;