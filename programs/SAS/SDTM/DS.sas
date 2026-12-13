/*=========================================================
  Study : HTN101-301
  Domain: DS - Disposition
  Input : RAW.DISPOSITION
  Output: SDTM.DS
=========================================================*/

/* 1. Clean and Map Raw Data */
data ds_stage;
    /* FIX 2: Lengths reduced to satisfy SD1082 */
    length STUDYID $12
           DOMAIN   $2
           SUBJID   $20
           DSTERM   $50
           DSDECOD  $50
           DSCAT    $40
           DSSTDTC  $10
           EPOCH    $20;
           
    set raw.ds;

    STUDYID = "HTN101-301";
    DOMAIN  = "DS";
    SUBJID  = strip(SUBJECT);

    _raw_term = upcase(strip(DSTERM));
    
    /* Map to strict CDISC CT. DO NOT USE "DISCONTINUED" */
    select (_raw_term);
        when ("COMPLETED")             DSDECOD = "COMPLETED";
        when ("ADVERSE EVENT", "AE")   DSDECOD = "ADVERSE EVENT";
        when ("LOST TO FOLLOW-UP")     DSDECOD = "LOST TO FOLLOW-UP";
        when ("WITHDRAWAL OF CONSENT") DSDECOD = "WITHDRAWAL BY SUBJECT";
        when ("PROTOCOL VIOLATION")    DSDECOD = "PROTOCOL VIOLATION";
        otherwise                      DSDECOD = "PROTOCOL VIOLATION"; 
    end;

    DSSTDTC = strip(DSDTC);
    DSCAT = upcase(strip(DSCAT));
    
    DS_SRCSEQ = _N_;
run;

/* 2. Collapse into exactly ONE terminal record per subject */
proc sql;
    create table ds_collapsed as
    select SUBJID,
           max(case when _raw_term = "COMPLETED" then 1 else 0 end) as is_completed,
           /* Grab the actual reason */
           max(case when _raw_term not in ("COMPLETED", "DISCONTINUED") 
                    then _raw_term end) as reason_term,
           min(DSSTDTC) as DSSTDTC,
           min(DS_SRCSEQ) as DS_SRCSEQ
    from ds_stage
    group by SUBJID;
quit;

/* 3. Rebuild the clean terminal record */
data ds_clean_terminal;
    set ds_collapsed;
    length STUDYID $12 DOMAIN $2 DSTERM $50 DSDECOD $50 DSCAT $40 EPOCH $20 DSSTDTC $10;

    STUDYID = "HTN101-301";
    DOMAIN  = "DS";
    DSCAT   = "DISPOSITION EVENT";
    
    if is_completed = 1 then do;
        DSTERM  = "COMPLETED";
        DSDECOD = "COMPLETED";
    end;
    else do;
        /* FIX 1: CT2005 - Both DSTERM and DSDECOD must be valid CT */
        if reason_term in ("AE", "ADVERSE EVENT") then do;
            DSTERM = "ADVERSE EVENT";
            DSDECOD = "ADVERSE EVENT";
        end;
        else if reason_term = "LOST TO FOLLOW-UP" then do;
            DSTERM = "LOST TO FOLLOW-UP";
            DSDECOD = "LOST TO FOLLOW-UP";
        end;
        else if reason_term = "WITHDRAWAL OF CONSENT" then do;
            DSTERM = "WITHDRAWAL BY SUBJECT";
            DSDECOD = "WITHDRAWAL BY SUBJECT";
        end;
        else do;
            DSTERM = "PROTOCOL VIOLATION";
            DSDECOD = "PROTOCOL VIOLATION";
        end;
        end;
run;


/* 4. Merge with DM to derive USUBJID and reference dates */
proc sort data=ds_clean_terminal; by STUDYID SUBJID; run;

proc sort data=sdtm.dm
          out=dm_ds(keep=STUDYID SUBJID USUBJID RFSTDTC RFXSTDTC RFXENDTC);
    by STUDYID SUBJID;
run;

data ds_dm;
    merge ds_clean_terminal(in=a)
          dm_ds(in=b);
    by STUDYID SUBJID;
    if a;

    RFSTDT  = input(substr(strip(RFSTDTC),1,10), yymmdd10.);
    RFXSTDT = input(substr(strip(RFXSTDTC),1,10), yymmdd10.);
    RFXENDT = input(substr(strip(RFXENDTC),1,10), yymmdd10.);
    DSSTDT  = input(substr(strip(DSSTDTC),1,10), yymmdd10.);
run;

/* 5. Derive DSSTDY and EPOCH */
data ds_derive;
    set ds_dm;

    if not missing(DSSTDT) and not missing(RFSTDT) then do;
        if DSSTDT >= RFSTDT then DSSTDY = DSSTDT - RFSTDT + 1;
        else DSSTDY = DSSTDT - RFSTDT;
    end;
    
    if not missing(DSSTDT) then do;
        if not missing(RFXSTDT) and DSSTDT < RFXSTDT then 
            EPOCH = "SCREENING";
        else if not missing(RFXSTDT) and not missing(RFXENDT) and DSSTDT <= RFXENDT then 
            EPOCH = "TREATMENT";
        else if not missing(RFXENDT) and DSSTDT > RFXENDT then 
            EPOCH = "FOLLOW-UP";
    end;
run;

/* 6. Assign DSSEQ */
proc sort data=ds_derive out=ds_sorted; by STUDYID USUBJID DSSTDT DS_SRCSEQ; run;

data ds_seq;
    set ds_sorted;
    by STUDYID USUBJID;
    retain DSSEQ;
    if first.USUBJID then DSSEQ=1;
    else DSSEQ+1;
run;

/* 7. Final Dataset */
data sdtm.ds (label="Disposition");
    retain STUDYID DOMAIN USUBJID DSSEQ DSTERM DSDECOD DSCAT EPOCH DSSTDTC DSSTDY ;
    set ds_seq;
    label
        STUDYID  = "Study Identifier"
        DOMAIN   = "Domain Abbreviation"
        USUBJID  = "Unique Subject Identifier"
        DSSEQ    = "Sequence Number"
        DSTERM   = "Reported Term for the Disposition Event"
        DSDECOD  = "Standardized Disposition Term"
        DSCAT    = "Category for Disposition Event"
        EPOCH    = "Epoch"
        DSSTDTC  = "Start Date/Time of Disposition Event"
        DSSTDY   = "Study Day of Start of Disposition Event";

    keep STUDYID DOMAIN USUBJID DSSEQ DSTERM DSDECOD DSCAT EPOCH DSSTDTC DSSTDY;
run;