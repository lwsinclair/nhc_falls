/* Caller for MPRVDRSIZE macro from MPRVDRSIZE.sas
   Categorizes nursing home providers as small (<=65 residents),
   medium (66-105), or large (>105) based on CASPER resident counts.
   Source: sanghavi-lab/nhc_falls/MPRVDRSIZE.sas */

/* Mock input: provider-level star data with resident counts */
data nhout.mdspre_claim_star;
  length m_prvdrnum $6.
         CAP_CNSUS_RSDNT_CNT 8.
         TRGTDT_YEAR 4.
         TRGTDT_QUARTER 4.
         uniqueid 8.;
  /* Small providers: <= 65 residents */
  m_prvdrnum='101010'; CAP_CNSUS_RSDNT_CNT=45; TRGTDT_YEAR=2013; TRGTDT_QUARTER=1; uniqueid=1; output;
  m_prvdrnum='101010'; CAP_CNSUS_RSDNT_CNT=50; TRGTDT_YEAR=2013; TRGTDT_QUARTER=2; uniqueid=2; output;
  m_prvdrnum='101010'; CAP_CNSUS_RSDNT_CNT=60; TRGTDT_YEAR=2013; TRGTDT_QUARTER=3; uniqueid=3; output;
  /* Medium providers: 66-105 residents */
  m_prvdrnum='202020'; CAP_CNSUS_RSDNT_CNT=75; TRGTDT_YEAR=2013; TRGTDT_QUARTER=1; uniqueid=4; output;
  m_prvdrnum='202020'; CAP_CNSUS_RSDNT_CNT=90; TRGTDT_YEAR=2013; TRGTDT_QUARTER=2; uniqueid=5; output;
  m_prvdrnum='202020'; CAP_CNSUS_RSDNT_CNT=100; TRGTDT_YEAR=2013; TRGTDT_QUARTER=3; uniqueid=6; output;
  /* Large providers: > 105 residents */
  m_prvdrnum='303030'; CAP_CNSUS_RSDNT_CNT=120; TRGTDT_YEAR=2013; TRGTDT_QUARTER=1; uniqueid=7; output;
  m_prvdrnum='303030'; CAP_CNSUS_RSDNT_CNT=150; TRGTDT_YEAR=2013; TRGTDT_QUARTER=2; uniqueid=8; output;
  m_prvdrnum='404040'; CAP_CNSUS_RSDNT_CNT=200; TRGTDT_YEAR=2013; TRGTDT_QUARTER=1; uniqueid=9; output;
run;

/* ---- MPRVDRSIZE macro (from MPRVDRSIZE.sas) ---- */
%macro MPRVDRSIZE(input, output);

proc sql;
create table prvdr_size as
select distinct m_prvdrnum,
       CAP_CNSUS_RSDNT_CNT as tot_res,
       TRGTDT_YEAR,
       TRGTDT_Quarter
from nhout.&input.;
quit;

proc sort data=prvdr_size;
by m_prvdrnum trgtdt_year trgtdt_quarter;
run;

data prvdr_size;
set prvdr_size;
prvdr_year=m_prvdrnum||trgtdt_year;
run;

data prvdr_size;
set prvdr_size;
by prvdr_year;
if tot_res<=65 then prvdrsize="s";
  else if tot_res<=105 then prvdrsize="m";
    else prvdrsize="l";
if last.prvdr_year;
run;

proc sql;
  create table nhout.&output. as
    select M.*,
           S.prvdrsize
    from nhout.&input. M left join prvdr_size S
    on M.m_prvdrnum=S.m_prvdrnum and M.trgtdt_year=S.trgtdt_year;
quit;

proc freq data=prvdr_size;
title "Provider size distribution from MPRVDRSIZE";
tables prvdrsize/missing;
run;

proc print data=nhout.&output.(keep=m_prvdrnum CAP_CNSUS_RSDNT_CNT TRGTDT_YEAR prvdrsize obs=9);
title "MPRVDRSIZE: Provider Size Classification";
run;

%mend MPRVDRSIZE;

%MPRVDRSIZE(mdspre_claim_star, mdspre_claim_nhsize)
