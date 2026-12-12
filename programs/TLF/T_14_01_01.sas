/*==========================================================
  Program : t_14_1_1.sas
  Study   : HTN101-301
  Purpose : Table 14.1.1-Subject Disposition
  Input   : ADAM.ADSL
  Output  : RTF / PDF
==========================================================*/


/* STEP 1: PREPARE ADSL DATASET */
data adsl1;
    set adam.adsl;
    length ARMN 8;

    if upcase(strip(TRT01P)) = "PLACEBO" then ARMN=1;
    else if index(upcase(strip(TRT01P)),"HTN-101") > 0
        then ARMN=2;
    else delete;
run;

/* STEP 2: CHECK RANDOMIZED SUBJECTS */
proc sql noprint;
    select ARM,
        count(distinct USUBJID) as N
    from adsl1
    group by ARM;
quit;

/* STEP 3: CALCULATE SUBJECT DISPOSITION COUNTS */
proc sql;
    create table summary as

    /* Treatment Group Summary */
    select ARMN as ARM,

        count(distinct USUBJID) as RANDOMIZED,

        sum(upcase(strip(SAFFL))="Y") as SAFETY,

        sum(upcase(strip(ITTFL))="Y") as ITT,

        sum(upcase(strip(PPROTFL))="Y") as PP,

        sum(upcase(strip(EOSSTT))="COMPLETED") as COMPLETED,

        sum(upcase(strip(EOSSTT))="DISCONTINUED") as DISCONTINUED,

        sum(index(upcase(strip(DCSREAS)),"ADVERSE EVENT") > 0) as AE,

        sum(index(upcase(strip(DCSREAS)),"LACK OF EFFICACY") > 0) as LACK_EFFICACY,

        sum(index(upcase(strip(DCSREAS)),"WITHDRAWAL BY SUBJECT") > 0) as WITHDRAWAL,

        sum(index(upcase(strip(DCSREAS)),"LOST TO FOLLOW") > 0) as LOST_FOLLOWUP,

        sum(index(upcase(strip(DCSREAS)),"PROTOCOL DEVIATION") > 0) as PROTOCOL_DEVIATION,

        sum(index(upcase(strip(DCSREAS)),"PHYSICIAN DECISION") > 0) as PHYSICIAN_DECISION

    from adsl1
    group by ARMN
    union all

    /* Overall Total */
    select 3 as ARM,

        count(distinct USUBJID) as RANDOMIZED,

        sum(upcase(strip(SAFFL))="Y") as SAFETY,

        sum(upcase(strip(ITTFL))="Y") as ITT,

        sum(upcase(strip(PPROTFL))="Y") as PP,

        sum(upcase(strip(EOSSTT))="COMPLETED") as COMPLETED,

        sum(upcase(strip(EOSSTT))="DISCONTINUED") as DISCONTINUED,

        sum(index(upcase(strip(DCSREAS)),"ADVERSE EVENT") > 0) as AE,

        sum(index(upcase(strip(DCSREAS)),"LACK OF EFFICACY") > 0) as LACK_EFFICACY,

        sum(index(upcase(strip(DCSREAS)),"WITHDRAWAL BY SUBJECT") > 0) as WITHDRAWAL,

        sum(index(upcase(strip(DCSREAS)),"LOST TO FOLLOW") > 0) as LOST_FOLLOWUP,

        sum(index(upcase(strip(DCSREAS)),"PROTOCOL DEVIATION") > 0) as PROTOCOL_DEVIATION,

        sum(index(upcase(strip(DCSREAS)),"PHYSICIAN DECISION") > 0) as PHYSICIAN_DECISION

    from adsl1;
quit;


/* STEP 4: CONVERT SUMMARY INTO TABLE ROWS */

data table1;
    set summary;
    length PARAM $40 CELL $30;

    array COUNTS[12]
        RANDOMIZED
        SAFETY
        ITT
        PP
        COMPLETED
        DISCONTINUED
        AE
        LACK_EFFICACY
        WITHDRAWAL
        LOST_FOLLOWUP
        PROTOCOL_DEVIATION
        PHYSICIAN_DECISION;
    do ORD=1 to 12;
        N=COUNTS[ORD];

        /* Calculate percentage */
        if RANDOMIZED > 0 then
            PCT=(N/RANDOMIZED)*100;
        else PCT=0;
        
        select(ORD);

            when(1) PARAM="Randomized";

            when(2) PARAM="Safety Population";

            when(3) PARAM="Intent-to-Treat Population";

            when(4) PARAM="Per-Protocol Population";

            when(5) PARAM="Completed Study";

            when(6) PARAM="Discontinued Study";

            when(7) PARAM="Adverse Event";

            when(8) PARAM="Lack of Efficacy";

            when(9) PARAM="Withdrawal by Subject";

            when(10) PARAM="Lost to Follow-up";

            when(11) PARAM="Protocol Deviation";

            when(12) PARAM="Physician Decision";

            otherwise;
        end;

        /* Count and percentage display */
        CELL=catx(" ",strip(put(N,8.)),
            cats("(",strip(put(PCT,5.1)),"%)"));

        output;
    end;
    
    keep ARM ORD PARAM CELL;
run;

/* STEP 5: TRANSPOSE TREATMENT GROUPS */
proc sort data=table1;
    by ORD PARAM;
run;

proc transpose data=table1
               out=table_final(drop=_NAME_)
               prefix=TRT_;
    by ORD PARAM;
    id ARM;
    var CELL;
run;

/* STEP 6: APPLY TREATMENT LABELS */
data table_final;
    set table_final;
    rename
        TRT_1 = PLACEBO
        TRT_2 = HTN101
        TRT_3 = TOTAL;
run;

/* STEP 7: GENERATE RTF REPORT */
ods listing close;

ods rtf file="&TABLEDIR/Subject_Disposition_Table(14.1.1).rtf"
    style=journal
    startpage=no;

/* Titles */
title1 j=c font="Times New Roman" height=12pt bold "Table 14.1.1";

title2 j=c font="Times New Roman" height=14pt bold "Subject Disposition";

title3 j=c font="Times New Roman" height=10pt italic "Population: All Randomized Subjects";


proc report data=table_final nowd
    split="|"

    style(report)=[frame=box rules=all cellspacing=0 cellpadding=4 width=100%]

    style(header)=[background=cx203864 foreground=white font_weight=bold just=center];

    columns ORD PARAM PLACEBO HTN101 TOTAL;

    define ORD / order noprint;

    define PARAM / display " "
        style(column)=[cellwidth=3.5in just=left];

    define PLACEBO / display "Placebo (N=25)"
        style(column)=[just=center];

    define HTN101 / display "HTN-101 50 mg (N=25)"
        style(column)=[just=center];

    define TOTAL / display "Total (N=50)"
        style(column)=[just=center];

    compute PARAM;

        if ORD in (1,5,6) then call define(_COL_,"style","style=[font_weight=bold]");
        
        if ORD >= 7 then call define(_COL_,"style","style=[leftmargin=15pt]");

    endcomp;
    
        /* Source and notes */
    compute after;
        line " ";
        line "Percentages are based on the number of Randomized subjects within each treatment group.";
        line "Source: ADSL (DCSREAS, EOSSTT). Program: t_14_1_1.sas.";
    endcomp;
run;

title;

ods rtf close;

ods listing;
title;
footnote;

