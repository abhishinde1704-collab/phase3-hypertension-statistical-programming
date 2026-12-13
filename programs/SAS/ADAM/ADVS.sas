/*==========================================================
 Study   : HTN101-301
 Dataset : ADVS
 Purpose : Vital Signs Analysis Dataset (ADVS)
 Input   : SDTM.VS and ADAM.ADSL
 Output  : ADAM.ADVS
==========================================================*/

/*----------------------------------------------------------
 STEP 1: Prepare subject-level information from ADSL
----------------------------------------------------------*/

proc sort data=adam.adsl
          out=adsl_advs;
    by USUBJID;
run;

data adsl_advs;
    set adsl_advs;

    keep STUDYID USUBJID TRT01P TRT01A TRTSDT
         TRTEDT SAFFL;
run;


/*----------------------------------------------------------
 STEP 2: Prepare vital signs records from SDTM.VS
----------------------------------------------------------*/

data vs_advs;
    set sdtm.vs;

    length PARAMCD $8 PARAM $40 AVALC $40 AVISIT $20 ;

    /* Convert assessment date */
    if not missing(VSDTC) then
        ADT = input(substr(strip(VSDTC),1,10), yymmdd10.);
    else ADT = .;

    format ADT date9.;

    /* Map vital signs parameters */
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

    /* Analysis value */
    AVAL  = VSSTRESN;
    AVALC = VSSTRESC;

    /* Carry visit information */
    AVISIT  = VISIT;
    AVISITN = input(strip(VISITNUM), best.);;

    /* Carry source sequence */
    ASEQ = VSSEQ;

    keep STUDYID USUBJID VSSEQ ASEQ
         VSTESTCD VSTEST VSORRES VSORRESU
         VSSTRESC VSSTRESN VSSTRESU
         VSDTC ADT AVISIT AVISITN
         PARAMCD PARAM AVAL AVALC;
run;


/*----------------------------------------------------------
 STEP 3: Merge with ADSL
----------------------------------------------------------*/

proc sort data=vs_advs;
    by USUBJID;
run;

data advs_pre;
    merge vs_advs(in=a)
          adsl_advs(in=b);
    by USUBJID;

    if a and b;

    /* Study day relative to first dose */
    if not missing(ADT) and not missing(TRTSDT) then do;
        if ADT >= TRTSDT then ADY = ADT - TRTSDT + 1;
        else ADY = ADT - TRTSDT;
    end;

    /* Safety population analysis flag */
    if SAFFL = 'Y' and not missing(AVAL) then
        ANL01FL = 'Y';
    else ANL01FL = ' ';

run;


/*----------------------------------------------------------
 STEP 4: Identify baseline records
 Baseline = last nonmissing assessment on or before TRTSDT
----------------------------------------------------------*/

proc sort data=advs_pre out=baseline_sort;
    where not missing(AVAL)
      and not missing(ADT)
      and not missing(TRTSDT)
      and ADT <= TRTSDT;

    by USUBJID PARAMCD descending ADT descending ASEQ;
run;


data baseline;
    set baseline_sort;
    by USUBJID PARAMCD;

    if first.PARAMCD;

    BASE = AVAL;
    BASEDT = ADT;
    BASESEQ = ASEQ;

    keep USUBJID PARAMCD BASE BASEDT BASESEQ;
run;


/*----------------------------------------------------------
 STEP 5: Merge baseline values into ADVS
----------------------------------------------------------*/

proc sort data=advs_pre;
    by USUBJID PARAMCD;
run;

proc sort data=baseline;
    by USUBJID PARAMCD;
run;


data final_advs;
    merge advs_pre(in=a)
          baseline;
    by USUBJID PARAMCD;

    if a;

    /* Baseline record flag */
    if not missing(BASESEQ) and ASEQ = BASESEQ
        then ABLFL = 'Y';
    else ABLFL = ' ';

    /* Change from baseline */
    if not missing(AVAL) and not missing(BASE) then do;
        CHG = AVAL - BASE;

        if BASE ne 0 then
            PCHG = (CHG / BASE) * 100;
    end;


/*----------------------------------------------------------
 STEP 6: Final Dataset
----------------------------------------------------------*/
data Adam.advs (Label="Vital Signs Analysis Dataset");

retain STUDYID USUBJID TRT01P TRT01A TRTSDT TRTEDT SAFFL PARAMCD 
       PARAM AVAL AVALC ADT ADY AVISIT AVISITN ASEQ BASE BASEDT
       BASESEQ ABLFL CHG PCHG ANL01FL;
       
set final_advs;

BY USUBJID PARAMCD ADT ASEQ;

    label
        PARAMCD = 'Parameter Code'
        PARAM   = 'Parameter'
        AVAL    = 'Analysis Value'
        AVALC   = 'Analysis Value (C)'
        ADT     = 'Analysis Date'
        ADY     = 'Analysis Relative Day'
        AVISIT  = 'Analysis Visit'
        AVISITN = 'Analysis Visit (N)'
        ASEQ    = 'Analysis Sequence Number'
        BASE    = 'Baseline Value'
        BASEDT  = 'End Date'
        BASESEQ = 'Baseline Source Sequence'
        ABLFL   = 'Baseline Record Flag'
        CHG     = 'Change from Baseline'
        PCHG    = 'Percent Change from Baseline'
        ANL01FL = 'Analysis Flag 01';

    format ADT BASEDT date9.;
    
    KEEP STUDYID USUBJID TRT01P TRT01A TRTSDT TRTEDT SAFFL PARAMCD 
         PARAM AVAL AVALC ADT ADY AVISIT AVISITN ASEQ BASE BASEDT
         BASESEQ ABLFL CHG PCHG ANL01FL;
run;
