/*==========================================================
 Program : QC_ADAE.sas
 Study   : HTN101-301
 Purpose : Quality Control of ADAE
==========================================================*/

/* 1. Dataset information */
proc contents data=adam.adae varnum;
run;

/* 2. Observation count */
proc sql;
    title "ADAE Observation Count";

    select count(*) as Total_Records,
           count(distinct USUBJID) as Unique_Subjects
    from adam.adae;
quit;

/* 3. Duplicate key check */
proc sort data=adam.adae
          out=qc_sorted
          dupout=qc_duplicates
          nodupkey;
    by STUDYID USUBJID AESEQ;
run;

title "Duplicate ADAE Records";

proc print data=qc_duplicates;
run;

/* 4. Missing key variables */
proc sql;
    title "Missing Key Variables";
    select
        sum(missing(STUDYID)) as Missing_STUDYID,
        sum(missing(USUBJID)) as Missing_USUBJID,
        sum(missing(AESEQ)) as Missing_AESEQ,
        sum(missing(AETERM)) as Missing_AETERM
    from adam.adae;
quit;


/* 5. Treatment date validation */
data qc_treatment_dates;
    set adam.adae;
    if not missing(TRTSDT) and not missing(TRTEDT)
       and TRTSDT > TRTEDT;
    keep USUBJID TRTSDT TRTEDT;
run;

title "Invalid Treatment Dates";

proc print data=qc_treatment_dates;
run;

/* 6. AE analysis date validation */
data qc_ae_dates;
    set adam.adae;
    if not missing(ASTDT) and not missing(AENDT)
       and ASTDT > AENDT;
    keep USUBJID AESEQ ASTDT AENDT;
run;

title "Invalid AE Dates";

proc print data=qc_ae_dates;
run;

/* 7. Relative day QC */
data qc_relative_days;
    set adam.adae;
    if not missing(ASTDT) and not missing(TRTSDT) then do;
        if ASTDT >= TRTSDT then
            EXPECT_ASTDY = ASTDT - TRTSDT + 1;
        else
            EXPECT_ASTDY = ASTDT - TRTSDT;
        if ASTDY ne EXPECT_ASTDY then
            ASTDY_ERROR = "Y";
    end;

    if not missing(AENDT) and not missing(TRTSDT) then do;
        if AENDT >= TRTSDT then
            EXPECT_AENDY = AENDT - TRTSDT + 1;
        else
            EXPECT_AENDY = AENDT - TRTSDT;
        if AENDY ne EXPECT_AENDY then
            AENDY_ERROR = "Y";
    end;

    if ASTDY_ERROR = "Y" or AENDY_ERROR = "Y";

    keep USUBJID AESEQ ASTDT AENDT TRTSDT
         ASTDY AENDY EXPECT_ASTDY EXPECT_AENDY;
run;

title "Relative Day Derivation Errors";

proc print data=qc_relative_days;
run;

/* 8. Frequency checks */
title "AE Severity";

proc freq data=adam.adae;
    tables AESEV / missing;
run;

title "AE Seriousness";

proc freq data=adam.adae;
    tables AESER / missing;
run;

title "AE Action Taken";

proc freq data=adam.adae;
    tables AEACN / missing;
run;

title "AE Outcome";

proc freq data=adam.adae;
    tables AEOUT / missing;
run;

title "Treatment Emergent Flag";

proc freq data=adam.adae;
    tables TRTEMFL / missing;
run;

/* 9. Invalid flag values */
data qc_invalid_flags;
    set adam.adae;
    if AESER not in ("Y","N","") or
       TRTEMFL not in ("Y","N","");

    keep USUBJID AESEQ AESER TRTEMFL;
run;

title "Invalid Flag Values";

proc print data=qc_invalid_flags;
run;


/* 10. Independent TRTEMFL validation */
data qc_trtemfl;
    set adam.adae;
    length EXPECT_TRTEMFL $1;

    if missing(ASTDT) or missing(TRTSDT) then
        EXPECT_TRTEMFL = "";
    else if ASTDT >= TRTSDT then
        EXPECT_TRTEMFL = "Y";
    else
        EXPECT_TRTEMFL = "N";

    if TRTEMFL ne EXPECT_TRTEMFL;

    keep USUBJID AESEQ ASTDT TRTSDT
         TRTEMFL EXPECT_TRTEMFL;
run;

title "TRTEMFL Derivation Differences";

proc print data=qc_trtemfl;
run;


/* 11. Sort Production and QC datasets */
proc sort data=adam.adae out=prod_adae;
    by STUDYID USUBJID AESEQ;
run;

data work.qc_adae;
    set adam.adae;
run;

proc sort data=work.qc_adae out=qc_adae_sorted;
    by STUDYID USUBJID AESEQ;
run;

/* 12. Compare datasets */
proc compare
    base=prod_adae
    compare=qc_adae_sorted
    criterion=0
    method=absolute
    listall
    out=qc_differences
    outbase
    outcomp
    outdif
    outnoequal;

    id STUDYID USUBJID AESEQ;
run;

title "ADAE QC Comparison Completed";