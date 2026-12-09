/*==========================================================
  Study       : HTN101-301
  Program     : L_14_02_01.SAS
  Purpose     : Subject Demographics Listing
  Input       : ADSL
  Output      : Demographics Listing (RTF)
==========================================================*/

/*----------------------------------------------------------
  1. Set Output Path
----------------------------------------------------------*/
%let OUTFILE= &LISTDIR/Subject_Demographics_Listing(l_14_2_1).rtf;


/*----------------------------------------------------------
  2. Sort ADSL Dataset
----------------------------------------------------------*/
proc sort data=adam.adsl
          out=work.adsl_demo;
    by TRT01A SITEID USUBJID;
run;


/*----------------------------------------------------------
  3. Prepare Demographics Listing Dataset
----------------------------------------------------------*/
data work.demo_listing;
    set work.adsl_demo;

    length AGE_DISPLAY $10;

    /* Display age */

    if not missing(AGE) then
        AGE_DISPLAY = strip(put(AGE, 3.));
    else
        AGE_DISPLAY = "Missing";

    label
        USUBJID     = "Subject ID"
        SITEID      = "Site ID"
        TRT01A      = "Treatment"
        AGE_DISPLAY = "Age (Years)"
        SEX         = "Sex"
        RACE        = "Race"
        ETHNIC      = "Ethnicity";
run;

/*----------------------------------------------------------
  4. Generate Demographics Listing
----------------------------------------------------------*/
options nodate nonumber orientation=landscape missing=" ";

ods listing close;

ods rtf file="&OUTFILE"
    style=Journal
    startpage=yes;

title1 "HTN101-301";
title2 "Phase III Hypertension Study";
title3 "Subject Demographics Listing";

proc report data=work.demo_listing
            nowd headline headskip
            split="|";

    columns
        USUBJID
        SITEID
        TRT01A
        AGE_DISPLAY
        SEX
        RACE
        ETHNIC;

    define USUBJID /
        display "Subject ID"
        style(column)=[cellwidth=1.7in];

    define SITEID /
        display "Site ID"
        style(column)=[cellwidth=0.8in];

    define TRT01A /
        display "Treatment"
        style(column)=[cellwidth=1.5in];

    define AGE_DISPLAY /
        display "Age|(Years)"
        style(column)=[cellwidth=0.8in];

    define SEX /
        display "Sex"
        style(column)=[cellwidth=0.7in];

    define RACE /
        display "Race"
        style(column)=[cellwidth=1.5in];

    define ETHNIC /
        display "Ethnicity"
        style(column)=[cellwidth=1.5in];

run;

title;

ods rtf close;
ods listing;


/*----------------------------------------------------------
  5. Validation
----------------------------------------------------------*/

proc freq data=work.demo_listing;
    tables TRT01A SEX RACE ETHNIC / missing;
run;

proc contents data=work.demo_listing;
run;
