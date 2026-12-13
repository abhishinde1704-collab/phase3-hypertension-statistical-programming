
/*==========================================================
 Program : qc_advs.sas
 Study   : HTN101-301
 Purpose : Independent QC for ADVS
 Source  : SDTM.VS and ADAM.ADSL
 Output  : WORK.QC_ADVS
==========================================================*/


/*----------------------------------------------------------
 STEP 1: Check source datasets
----------------------------------------------------------*/

proc contents data=sdtm.vs varnum;
run;

proc contents data=adam.adsl varnum;
run;

proc contents data=adam.advs varnum;
run;


/*----------------------------------------------------------
 STEP 2: Prepare independent VS source
----------------------------------------------------------*/

data qc_vs;
    set sdtm.vs;

    length PARAMCD $8 PARAM $40 AVALC $40;

    /* Analysis date */
    if not missing(VSDTC) then
        ADT = input(substr(strip(VSDTC),1,10), yymmdd10.);
    else ADT = .;

    format ADT date9.;

    /* Parameter mapping */
    select (upcase(strip(VSTESTCD)));

        when ('SYSBP') do;
            PARAMCD = 'SYSBP';
            PARAM = 'Systolic Blood Pressure';
        end;

        when ('DIABP') do;
            PARAMCD = 'DIABP';
            PARAM = 'Diastolic Blood Pressure';
        end;

        when ('PULSE') do;
            PARAMCD = 'PULSE';
            PARAM = 'Pulse Rate';
        end;

        when ('WEIGHT') do;
            PARAMCD = 'WEIGHT';
            PARAM = 'Weight';
        end;

        otherwise delete;
    end;

    AVAL = VSSTRESN;
    AVALC = VSSTRESC;

    AVISIT = VISIT;
    AVISITN = VISITNUM;

    ASEQ = VSSEQ;

    keep STUDYID USUBJID VSSEQ ASEQ
         PARAMCD PARAM AVAL AVALC
         ADT AVISIT AVISITN;
run;


/*----------------------------------------------------------
 STEP 3: Merge subject-level information
----------------------------------------------------------*/

proc sort data=qc_vs;
    by USUBJID;
run;

proc sort data=adam.adsl
          out=qc_adsl;
    by USUBJID;
run;

data qc_pre;
    merge qc_vs(in=a)
          qc_adsl(in=b
              keep=USUBJID TRT01P TRT01A TRTSDT
                   TRTEDT SAFFL);

    by USUBJID;

    if a and b;

    /* Study day */
    if not missing(ADT) and not missing(TRTSDT) then do;
        if ADT >= TRTSDT then ADY = ADT - TRTSDT + 1;
        else ADY = ADT - TRTSDT;
    end;

    /* Analysis flag */
    if SAFFL = 'Y' and not missing(AVAL) then
        ANL01FL = 'Y';
    else ANL01FL = ' ';
run;


/*----------------------------------------------------------
 STEP 4: Independently derive baseline
----------------------------------------------------------*/

proc sort data=qc_pre out=qc_baseline_sort;
    where not missing(AVAL)
      and not missing(ADT)
      and not missing(TRTSDT)
      and ADT <= TRTSDT;

    by USUBJID PARAMCD descending ADT descending ASEQ;
run;

data qc_baseline;
    set qc_baseline_sort;
    by USUBJID PARAMCD;

    if first.PARAMCD;

    BASE = AVAL;
    BASEDT = ADT;
    BASESEQ = ASEQ;

    keep USUBJID PARAMCD BASE BASEDT BASESEQ;
run;


/*----------------------------------------------------------
 STEP 5: Derive QC ADVS
----------------------------------------------------------*/

proc sort data=qc_pre;
    by USUBJID PARAMCD;
run;

proc sort data=qc_baseline;
    by USUBJID PARAMCD;
run;

data work.qc_advs;
    merge qc_pre(in=a)
          qc_baseline;

    by USUBJID PARAMCD;

    if a;

    /* Baseline flag */
    if not missing(BASESEQ) and ASEQ = BASESEQ then
        ABLFL = 'Y';
    else ABLFL = ' ';

    /* Change from baseline */
    if not missing(AVAL) and not missing(BASE) then do;

        CHG = AVAL - BASE;

        if BASE ne 0 then
            PCHG = (CHG / BASE) * 100;

    end;

    format ADT BASEDT date9.;
run;


/*----------------------------------------------------------
 STEP 6: Compare record counts
----------------------------------------------------------*/

proc sql;
    title "QC: Record Count Comparison";

    select 'Production ADVS' as Dataset,
           count(*) as Records
    from adam.advs

    union all

    select 'Independent QC ADVS',
           count(*)
    from work.qc_advs;
quit;


/*----------------------------------------------------------
 STEP 7: Compare subject counts
----------------------------------------------------------*/

proc sql;
    title "QC: Unique Subject Count";

    select 'Production ADVS' as Dataset,
           count(distinct USUBJID) as Subjects
    from adam.advs

    union all

    select 'Independent QC ADVS',
           count(distinct USUBJID)
    from work.qc_advs;
quit;


/*----------------------------------------------------------
 STEP 8: Check parameter distribution
----------------------------------------------------------*/

proc freq data=adam.advs;
    title "Production ADVS: Parameter Distribution";
    tables PARAMCD / missing;
run;

proc freq data=work.qc_advs;
    title "QC ADVS: Parameter Distribution";
    tables PARAMCD / missing;
run;


/*----------------------------------------------------------
 STEP 9: Check baseline records
----------------------------------------------------------*/

proc sql;
    title "QC: Baseline Flag Counts";

    select PARAMCD,
           count(*) as Baseline_Count
    from adam.advs
    where ABLFL = 'Y'
    group by PARAMCD;

    select PARAMCD,
           count(*) as Baseline_Count
    from work.qc_advs
    where ABLFL = 'Y'
    group by PARAMCD;
quit;


/* Check multiple baseline records per subject and parameter */

proc sql;
    title "QC: Multiple Baseline Records";

    select USUBJID, PARAMCD, count(*) as Baseline_Count
    from adam.advs
    where ABLFL = 'Y'
    group by USUBJID, PARAMCD
    having calculated Baseline_Count > 1;
quit;


/*----------------------------------------------------------
 STEP 10: Check change from baseline
----------------------------------------------------------*/

data qc_chg_check;
    set adam.advs;

    if not missing(AVAL) and not missing(BASE) then do;

        EXPECTED_CHG = AVAL - BASE;

        if abs(CHG - EXPECTED_CHG) > 0.000001
           or missing(CHG) then
            CHG_ERROR = 'Y';
    end;

    if not missing(BASE) and BASE ne 0
       and not missing(CHG) then do;

        EXPECTED_PCHG = (CHG / BASE) * 100;

        if abs(PCHG - EXPECTED_PCHG) > 0.000001
           or missing(PCHG) then
            PCHG_ERROR = 'Y';
    end;
run;

proc freq data=qc_chg_check;
    title "QC: Change Calculation Errors";
    tables CHG_ERROR PCHG_ERROR / missing;
run;


/*----------------------------------------------------------
 STEP 11: Check study day
----------------------------------------------------------*/

data qc_day_check;
    set adam.advs;

    if not missing(ADT) and not missing(TRTSDT) then do;

        if ADT >= TRTSDT then
            EXPECTED_ADY = ADT - TRTSDT + 1;
        else
            EXPECTED_ADY = ADT - TRTSDT;

        if ADY ne EXPECTED_ADY then ADY_ERROR = 'Y';
    end;
run;

proc freq data=qc_day_check;
    title "QC: Study Day Errors";
    tables ADY_ERROR / missing;
run;


/*----------------------------------------------------------
 STEP 12: Check duplicate source records
----------------------------------------------------------*/

proc sort data=adam.advs
          out=qc_dup_check
          dupout=qc_duplicates
          nodupkey;

    by USUBJID ASEQ;
run;

proc sql;
    title "QC: Duplicate Record Count";

    select count(*) as Duplicate_Records
    from qc_duplicates;
quit;


/*----------------------------------------------------------
 STEP 13: Compare production and QC ADVS
----------------------------------------------------------*/

proc sort data=adam.advs out=prod_sorted;
    by USUBJID PARAMCD ASEQ;
run;

proc sort data=work.qc_advs out=qc_sorted;
    by USUBJID PARAMCD ASEQ;
run;

proc compare base=prod_sorted
             compare=qc_sorted
             criterion=0.000001
             method=absolute
             listall;

    id USUBJID PARAMCD ASEQ;

    var ADT ADY AVAL AVALC BASE BASEDT
        CHG PCHG ABLFL ANL01FL;

run;


/*----------------------------------------------------------
 STEP 14: End QC
----------------------------------------------------------*/

title;
footnote;

%put NOTE: Independent ADVS QC program completed.;
