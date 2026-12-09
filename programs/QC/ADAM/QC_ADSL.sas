/*==========================================================
  Program : qc_adsl.sas
  Study   : HTN101-301
  Purpose : Independent QC for ADaM Subject-Level Analysis Dataset
  Input   : ADAM.ADSL, SDTM.DM, SDTM.EX, SDTM.DS
  Output  : Validation Log / Listings
==========================================================*/

/*----------------------------------------------------------
1.Check number of observations and duplicate subjects
----------------------------------------------------------*/

/* Check total observations */
proc sql;
    select count(*) as Total_Observations
    from adam.adsl;
quit;

/* Check unique subjects */
proc sql;
    select count(distinct USUBJID) as Unique_Subjects
    from adam.adsl;
quit;

/* Check duplicate USUBJID */
proc sort data=adam.adsl
          out=adsl_sorted;
    by USUBJID;
run;

data qc_duplicates;
    set adsl_sorted;
    by USUBJID;
    if not (first.USUBJID and last.USUBJID);
run;

proc print data=qc_duplicates;
    title "QC: Duplicate Subjects in ADSL";
run;

/*----------------------------------------------------------
2. Check missing important variables
----------------------------------------------------------*/
proc sql;
    create table qc_missing as
    select *
    from adam.adsl
    where missing(STUDYID)
       or missing(USUBJID)
       or missing(SUBJID)
       or missing(AGE)
       or missing(SEX)
       or missing(ARM)
       or missing(ARMCD)
       or missing(ACTARM)
       or missing(ACTARMCD)
       or missing(TRT01P)
       or missing(TRT01A);
quit;

proc print data=qc_missing;
    title "QC: Missing Important ADSL Variables";
run;

/*----------------------------------------------------------
3. Check treatment distribution
----------------------------------------------------------*/
proc freq data=adam.adsl;
    tables ARM ARMCD ACTARM ACTARMCD
           TRT01P TRT01PN TRT01A TRT01AN
           / missing;
    title "QC: Treatment Distribution";
run;

/*----------------------------------------------------------
4. Check TRT01PN and TRT01AN derivations
----------------------------------------------------------*/
data qc_trt;
    set adam.adsl;

    if TRT01P = "HTN-101 50 mg" and TRT01PN ne 1
        then QC_TRT01PN = "ERROR";
    else if TRT01P = "Placebo" and TRT01PN ne 2
        then QC_TRT01PN = "ERROR";
    else QC_TRT01PN = "PASS";

    if TRT01A = "HTN-101 50 mg" and TRT01AN ne 1
        then QC_TRT01AN = "ERROR";
    else if TRT01A = "Placebo" and TRT01AN ne 2
        then QC_TRT01AN = "ERROR";
    else QC_TRT01AN = "PASS";
run;

proc freq data=qc_trt;
    tables QC_TRT01PN QC_TRT01AN;
run;

/*----------------------------------------------------------
5. Check treatment dates and duration
----------------------------------------------------------*/
data qc_dates;
    set adam.adsl;

    /* Check treatment dates */
    if missing(TRTSDT) or missing(TRTEDT) then
        QC_DATE = "MISSING";
    else if TRTSDT > TRTEDT then
        QC_DATE = "ERROR";
    else QC_DATE = "PASS";

    /* Check treatment duration */
    if not missing(TRTSDT) and not missing(TRTEDT) then do;
        if TRTDURD ne (TRTEDT - TRTSDT + 1)
            then QC_DUR = "ERROR";
        else QC_DUR = "PASS";
    end;
    else QC_DUR = "MISSING";
run;

proc freq data=qc_dates;
    tables QC_DATE QC_DUR;
run;

/*----------------------------------------------------------
6. Check population flags
----------------------------------------------------------*/
proc freq data=adam.adsl;
    tables ITTFL SAFFL COMPLFL / missing;
    title "QC: Population Flags";
run;

data qc_flags;
    set adam.adsl;

    if ITTFL not in ("Y", "N", " ") then
        QC_ITT = "ERROR";
    else QC_ITT = "PASS";
    
    if SAFFL not in ("Y", "N", " ") then
        QC_SAF = "ERROR";
    else QC_SAF = "PASS";

    if COMPLFL not in ("Y", "N", " ") then
        QC_COMPL = "ERROR";
    else QC_COMPL = "PASS";
run;

proc freq data=qc_flags;
    tables QC_ITT QC_SAF QC_COMPL;
run;

/*----------------------------------------------------------
7. Check BASESBP and BASEDBP
----------------------------------------------------------*/
proc sql;
    create table qc_baseline as
    select
        a.USUBJID,
        a.BASESBP,
        a.BASEDBP,

        max(case
            when b.VSTESTCD = "SYSBP"
            then b.VSSTRESN
        end) as QC_BASESBP,
        
        max(case
            when b.VSTESTCD = "DIABP"
            then b.VSSTRESN
        end) as QC_BASEDBP
    from adam.adsl as a

    left join sdtm.vs as b
        on a.USUBJID = b.USUBJID
        and b.VSBLFL = "Y"

    group by a.USUBJID,
             a.BASESBP,
             a.BASEDBP;
quit;

data qc_baseline_final;
    set qc_baseline;

    if BASESBP ne QC_BASESBP then
        QC_SBP = "ERROR";
    else QC_SBP = "PASS";

    if BASEDBP ne QC_BASEDBP then
        QC_DBP = "ERROR";
    else QC_DBP = "PASS";
run;

proc freq data=qc_baseline_final;
    tables QC_SBP QC_DBP;
run;

/*----------------------------------------------------------
8. Check DOMAIN and date formats
----------------------------------------------------------*/
proc freq data=adam.adsl;
    tables DOMAIN / missing;
run;

/* Check variable attributes and formats */

proc contents data=adam.adsl varnum;
    title "QC: ADSL Variable Attributes";
run;

/*----------------------------------------------------------
9. Check treatment duration using PROC MEANS
----------------------------------------------------------*/
proc means data=adam.adsl
           n nmiss min max mean;
    var AGE TRTSDT TRTEDT TRTDURD
        BASESBP BASEDBP;
    title "QC: Summary Statistics of ADSL";
run;
