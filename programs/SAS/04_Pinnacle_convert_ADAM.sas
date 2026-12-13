/*==========================================================
  Program : 04_Pinnacle_convert_ADAM.sas
  Project : Phase III Hypertension Clinical Trial
  Purpose : Convert ADAM datasets into XPT format
==========================================================*/

/* Export ADSL */
libname xptADSL xport "/home/u64305129/Project/HTN101/Pinnacle 21/ADAM/adsl.xpt";

data xptADSL.adsl;
    set adam.adsl;
run;

libname xptadsl clear;

/* Export ADAE */
libname xptADAE xport "/home/u64305129/Project/HTN101/Pinnacle 21/ADAM/adae.xpt";

data xptADAE.adae;
    set adam.adae;
run;

libname xptadae clear;

/* Export ADVS */
libname xptADVS xport "/home/u64305129/Project/HTN101/Pinnacle 21/ADAM/advs.xpt";

data xptADVS.advs;
    set adam.advs;
run;

libname xptadvs clear;