/*==================================================================
  Program : t_14_2_1.sas
  Study   : HTN101-301
  Purpose : Table 14.2.1- DEMOGRAPHIC AND BASELINE CHARACTERISTICS
  Input   : ADAM.ADSL
  Output  : RTF / PDF
===================================================================*/

/*==========================================================
  CLEAN PREVIOUS INTERMEDIATE DATASETS
==========================================================*/

proc datasets library=work nolist;
    delete adsl_itt
           _all
           _long
           _sum
           _cont
           _cat
           _cat2
           _sections
           _heading
           _data
           _wide
           _wide_final
           final_table;
quit;

/* STEP 1: Select ITT population */

data adsl_itt;
    set adam.adsl(drop=ARM);
    length ARM $1 AGEGR1 $20;
    where ITTFL = 'Y';

    if upcase(strip(TRT01A)) = 'PLACEBO' then ARM = 'P';
    else if upcase(strip(TRT01A)) = 'HTN-101 50 MG' then ARM = 'H';

    if ARM in ('P','H');

    /* Age group */
    if not missing(AGE) then do;
        if AGE < 65 then AGEGR1 = '<65 years';
        else AGEGR1 = '>=65 years';
    end;
run;


/* STEP 2: Add overall population */

data _all;
    length ARM $20;
    set adsl_itt(in=a)
        adsl_itt(in=b);

    if a then ARM = ARM;
    else if b then ARM = 'T';
run;


/*  STEP 3: Continuous variable summary macro */
/*  AGE: n, Mean (SD), Median, Min, Max */
/*  Other variables: Mean (SD) */

%macro addcont(var=,mode=,roword=,label=);
    proc summary data=_all nway;
        class ARM;
        var &var;

        output out=_sum(drop=_TYPE_ _FREQ_)
            n=N
            mean=MEAN
            std=SD
            median=MEDIAN
            min=MIN
            max=MAX;
    run;

    data _cont;
        set _sum;
        length parameter $60 value $40;
        %if &mode=AGE %then %do;
            roword=2; parameter='    n';
            value=strip(put(N,8.));
            output;
            roword=3; parameter='    Mean (SD)';
            value=cats(put(MEAN,6.1),' (',put(SD,6.2),')');
            output;

            roword=4; parameter='    Median';
            value=strip(put(MEDIAN,6.1));
            output;

            roword=5; parameter='    Min, Max';
            value=cats(strip(put(MIN,6.)), ', ',strip(put(MAX,6.)));
            output;

        %end;

        %else %do;
            roword=&roword; parameter="&label";
            value=cats(put(MEAN,6.1),' (',put(SD,6.2),')');
            output;
        %end;

        keep roword parameter ARM value;
    run;

    proc append base=_long data=_cont; run;
%mend addcont;

/* Initialize final long dataset */

data _long;
    length roword 8
           parameter $60
           ARM $20
           value $40;
    stop;
run;

/* Age statistics */
%addcont(var=AGE,mode=AGE);

/* Baseline SBP */
%addcont(
    var=BASESBP,
    mode=MEAN,
    roword=17,
    label=%str(Baseline SBP (mmHg), Mean (SD)));

/* Baseline DBP */
%addcont(
    var=BASEDBP,
    mode=MEAN,
    roword=18,
    label=%str(Baseline DBP (mmHg), Mean (SD)));


/*-------------------------------------------------------------
 STEP 4: Categorical frequency and percentage macro 
 Percentage denominator = total ITT subjects in each arm
-------------------------------------------------------------*/

%macro addcat(roword=,label=,where=);

    proc sql;
        create table _cat as
        select ARM,
               count(distinct USUBJID) as DENOM,
               count(distinct
                   case when (&where)
                   then USUBJID end) as CNT
        from _all
        group by ARM;
    quit;

    data _cat2;
        set _cat;
        length parameter $60 value $40;
        
        roword=&roword;
        parameter="&label";
        
        if DENOM > 0 then PCT = 100*CNT/DENOM;
        else PCT = 0;

        value = cats(strip(put(CNT,8.)),' (',strip(put(PCT,5.1)), '%)');

        keep roword parameter ARM value;
    run;

    proc append base=_long data=_cat2; run;
    
%mend addcat;


/*  STEP 5: Age group */
/* Change AGEGR1 values if your ADSL uses different values */

/* Age groups */
%addcat(
    roword=7, 
    label=%str(<65 years),
    where=AGEGR1='<65 years');

%addcat(
    roword=8, 
    label=%str(>=65 years),
    where=AGEGR1='>=65 years');


/*  STEP 6: Sex */
/* Assumes SEX values are M and F */

%addcat(
    roword=10, 
    label=    Male,
    where=upcase(strip(SEX))='M');

%addcat(
    roword=11,
    label=    Female,
    where=upcase(strip(SEX))='F');


/*  STEP 7: Race */
/* Assumes standard ADSL race values */

%addcat(
    roword=13, 
    label=    White,
    where=upcase(strip(RACE))='WHITE');

%addcat(
    roword=14, 
    label=    Black or African American,
    where=upcase(strip(RACE))='BLACK OR AFRICAN AMERICAN');

%addcat(
    roword=15, 
    label=    Asian,
    where=upcase(strip(RACE))='ASIAN');

%addcat(
    roword=16, 
    label=    Other,
    where=upcase(strip(RACE))='OTHER');

/*==========================================================
  CREATE SECTION HEADINGS
==========================================================*/

data _sections;
    length parameter $60
           ARM $20
           value $40;

    roword=1;
    parameter='Age (years)';
    output;

    roword=6;
    parameter='Age Group, n (%)';
    output;

    roword=9;
    parameter='Sex, n (%)';
    output;

    roword=12;
    parameter='Race, n (%)';
    output;
run;

proc append base=_long data=_sections;
run;


/* STEP 8: Separate section headings and data */

data _heading _data;
    set _long;

    if missing(ARM) then output _heading;
    else output _data;
run;


/* STEP 9: Transpose treatment groups */

proc sort data=_data;
    by roword parameter ARM;
run;

proc transpose data=_data
    out=_wide(drop=_NAME_);

    by roword parameter;
    id ARM;
    var value;
run;


/* STEP 10: Rename treatment columns */

data _wide_final;
    set _wide;

    rename
        P = Placebo
        H = HTN101
        T = Total;
run;


/* STEP 11: Combine headings and treatment rows */

data final_table;
    set _wide_final _heading;
run;

proc sort data=final_table;
    by roword;
run;



/*==========================================================
  STEP 12: FINAL TABLE 14.2.1 RTF OUTPUT
  FIX: Keep all treatment columns in one combined table
==========================================================*/

/* Sort final table */
proc sort data=final_table;
    by roword;
run;

/* Page settings */
options nodate nonumber
        orientation=landscape
        papersize=A4
        leftmargin=0.35in
        rightmargin=0.35in
        topmargin=0.40in
        bottommargin=0.40in
        missing=' ';

ods listing close;
ods escapechar='^';

/* Open RTF */
ods rtf file="&TABLEDIR/Demographic_and_Baseline_Characteristics(14.2.1).rtf"
    style=journal
    bodytitle
    startpage=no;

/* Titles */
title1 j=c font="Times New Roman" height=12pt bold "Table 14.2.1";

title2 j=c font="Times New Roman" height=14pt bold "Demographic and Baseline Characteristics";

title3 j=c font="Times New Roman" height=10pt italic "Population: Intent-to-Treat (ITT)";

/* Generate combined report */
proc report data=final_table nowd
    headline
    headskip
    missing

    style(report)=[
        outputwidth=9.0in
        frame=box
        rules=all
        cellspacing=0
        cellpadding=1
        bordercolor=black
        font_face="Times New Roman"
        font_size=9pt
        just=center  ]

    style(header)=[
        background=cx203864
        foreground=white
        font_face="Times New Roman"
        font_size=9pt
        font_weight=bold
        just=center
        vjust=center
        bordercolor=black
        cellpadding=2 ]

    style(column)=[
        font_face="Times New Roman"
        font_size=9pt
        foreground=black
        bordercolor=black
        vjust=center
        cellpadding=1 ];

    /* All four columns in ONE table */
    column roword parameter Placebo HTN101 Total;
    define roword / order noprint;
    define parameter / display
        " "
        style(header)=[just=center]
        style(column)=[
            cellwidth=2.1in
            just=left ];

    define Placebo / display
        "Placebo (N=50)"
        style(column)=[
            cellwidth=1.5in
            just=center ];

    define HTN101 / display
        "HTN-101 50 mg (N=50)"
        style(column)=[
            cellwidth=1.7in
            just=center ];

    define Total / display
        "Total (N=100)"
        style(column)=[
            cellwidth=1.7in
            just=center ];

    /* Section headings */
    compute parameter;
        if roword in (1,6,9,12) then call define(_row_,'style','style=[font_weight=bold]' );
    endcomp;

    /* Source and notes */
    compute after;
        line " ";
        line "Source: ADAM.ADSL. Baseline characteristics derived according to the SAP.";
        line "Note: Percentages are calculated using the ITT population denominator in each treatment group.";
    endcomp;

run;

/* Close RTF */
ods rtf close;

title;
footnote;

ods listing;
