/*==========================================================
  Study       : HTN101-301
  Program     : F_14_03_01.SAS
  Purpose     : Mean (SE) Systolic Blood Pressure (SBP) 
                by Visit and Treatment Group first
  Input       : ADSL, SDTM-VS
  Output      : Mean SBP
==========================================================*/

/* STEP 1: ITT population */

data fig_adsl;
    set adam.adsl;
    where ITTFL = 'Y';
    keep USUBJID TRT01A BASESBP;
run;
	

/* STEP 2: Baseline SBP */

data fig_baseline;
    set fig_adsl;
    length AVISIT $20;
    if not missing(BASESBP);

    AVAL = BASESBP;
    AVISIT = 'Baseline';
    AVISITN = 0;

    keep USUBJID TRT01A AVAL AVISIT AVISITN;
run;



/* STEP 3A: Filter SBP records from SDTM.VS */

data fig_vs_sbp;
    set sdtm.vs;
    where upcase(strip(VSTESTCD)) = 'SYSBP'
          and not missing(VSSTRESN);
run;


/* STEP 3B: Sort both datasets */

proc sort data=fig_adsl;
    by USUBJID;
run;

proc sort data=fig_vs_sbp;
    by USUBJID;
run;


/* STEP 3C: Merge SBP records with ITT population */

data fig_post;
    merge fig_vs_sbp(in=a)
          fig_adsl(in=b);
    by USUBJID;

    if a and b;

    length AVISIT $20;

    AVAL = VSSTRESN;
    AVISIT = strip(VISIT);
    AVISITN = VISITNUM;

    /* Exclude screening and baseline records */
    if upcase(strip(AVISIT)) in
       ('SCREENING','BASELINE') then delete;

    keep USUBJID TRT01A AVAL AVISIT AVISITN;
run;

/* STEP 4: Combine baseline and post-baseline */

data fig_sbp;
    set fig_baseline fig_post;
run;


/* STEP 5: Calculate Mean, SD, SE and N */

proc sort data=fig_sbp;
    by TRT01A AVISITN AVISIT;
run;

proc means data=fig_sbp noprint;
    by TRT01A AVISITN AVISIT;
    var AVAL;

    output out=fig_summary
        n=N
        mean=MEAN
        std=SD;
run;

/*  Calculate SE and error bar limits */

data fig_summary;
    set fig_summary;

    SE = SD / sqrt(N);

    LOWER = MEAN - SE;
    UPPER = MEAN + SE;

    format MEAN SE LOWER UPPER 8.2;
run;

/*----------------------------------------------------------
  STEP 6: Export Figure 14.3.1 to RTF
----------------------------------------------------------*/

ods listing close;

ods rtf file="&FIGDIR/Figure_14_3_1_Mean_SBP.rtf"
    style=journal
    startpage=no;

title1 "HTN101-301";
title2 "Figure 14.3.1";
title3 "Mean (SE) Systolic Blood Pressure by Visit and Treatment Group";
footnote1 "Population: Intent-to-Treat (ITT)";

proc sgplot data=fig_summary;

    series x=AVISITN y=MEAN /
        group=TRT01A
        markers
        lineattrs=(thickness=2);

    scatter x=AVISITN y=MEAN /
        group=TRT01A
        yerrorlower=LOWER
        yerrorupper=UPPER;

    xaxis label="Visit"
      values=(0 3 4 5)
      valuesdisplay=("Baseline" "Week 4" "Week 8" "Week 12")
      fitpolicy=rotate;
      
   yaxis label="Mean Systolic Blood Pressure (mmHg)"
      min=130
      max=155
      values=(130 135 140 145 150 155);

run;

ods rtf close;
ods listing;

title;
footnote;