/* Caller for MREGION macro from MREGION.sas
   Maps nursing home provider state FIPS codes to US census regions
   (northeast, midwest, south, west).
   Source: sanghavi-lab/nhc_falls/MREGION.sas */

/* Mock state crosswalk — substitutes the proc import from statecode.csv */
data statecode;
  length state $2. statecode $2.;
  input state $ statecode $;
datalines;
CT  9
ME 23
MA 25
NH 33
RI 44
VT 50
NJ 34
NY 36
PA 42
IL 17
IN 18
MI 26
OH 39
WI 55
IA 19
KS 20
MN 27
MO 29
NE 31
ND 38
SD 46
FL 12
GA 13
MD 24
NC 37
SC 45
VA 51
WV 54
AL  1
KY 21
MS 28
TN 47
AR  5
LA 22
OK 40
TX 48
AZ  4
CO  8
ID 16
NM 35
MT 30
UT 49
NV 32
WY 56
AK  2
CA  6
HI 15
OR 41
WA 53
;
run;

/* Reformat statecode to zero-padded 2-digit FIPS codes (e.g. "09" for CT) */
data statecode;
set statecode;
statecode = put(input(statecode, 2.), z2.);
run;

/* Mock provider data with state abbreviations */
data nhout.mdspre_claim_nhsize;
  length m_prvdrnum $6. prvdr_state_cd $2.;
  m_prvdrnum='101010'; prvdr_state_cd='CT'; output;
  m_prvdrnum='101010'; prvdr_state_cd='CT'; output;
  m_prvdrnum='202020'; prvdr_state_cd='IL'; output;
  m_prvdrnum='202020'; prvdr_state_cd='IL'; output;
  m_prvdrnum='303030'; prvdr_state_cd='TX'; output;
  m_prvdrnum='303030'; prvdr_state_cd='TX'; output;
  m_prvdrnum='404040'; prvdr_state_cd='CA'; output;
  m_prvdrnum='404040'; prvdr_state_cd='CA'; output;
run;

/* ---- MREGION macro (from MREGION.sas, path substitution applied) ---- */
%Macro MREGION(input, output);

proc sql;
create table mdsinside_statecd as
select distinct m_prvdrnum, prvdr_state_cd as state
from nhout.&input.;
quit;

proc sort data=mdsinside_statecd nodupkey;
by m_prvdrnum;
run;

proc sort data=mdsinside_statecd;
by state;
run;

proc sort data=statecode;
by state;
run;

data mdsinside_statecd;
merge mdsinside_statecd(in=inm)
      statecode;
by state;
if m_prvdrnum^="";
run;

/* Region boundaries using zero-padded FIPS codes (Jenner put(n,z2.) format) */
data mdsinside_region;
set mdsinside_statecd;
label region="NH region: northeast, midwest, south, west";
if statecode in ("09" "23" "25" "33" "44" "50" "34" "36" "42")
  then region="northeast";
else if statecode in ("18" "17" "26" "39" "55" "19" "20" "27"
                      "29" "31" "38" "46")
  then region="midwest";
else if statecode in ("10" "11" "12" "13" "24" "37" "45" "51"
                      "54" "01" "21" "28" "47" "05" "22" "40" "48")
  then region="south";
else if statecode in ("04" "08" "16" "35" "30" "49" "32" "56"
                      "02" "06" "15" "41" "53")
  then region="west";
run;

proc sort data=nhout.&input. out=&input.;
by m_prvdrnum;
run;

proc sort data=mdsinside_region;
by m_prvdrnum;
run;

data nhout.&output.;
merge &input.(in=inm)
      mdsinside_region;
by m_prvdrnum;
if inm;
run;

proc freq;
table region/missing;
run;

%mend MREGION;

%MREGION(mdspre_claim_nhsize, mdspre_claim_region)

proc print data=nhout.mdspre_claim_region(keep=m_prvdrnum prvdr_state_cd region);
  title "MREGION: Census Region Assignment by State FIPS Code";
run;
