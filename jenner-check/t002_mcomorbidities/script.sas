/* Caller for MCOMORBIDITIES macro from MCOMORBIDITIES.sas
   Computes combined Charlson-Elixhauser comorbidity scores from
   ICD-9 diagnosis codes for nursing home fall patients.
   Source: sanghavi-lab/nhc_falls/MCOMORBIDITIES.sas */

/* Build mock input with ICD-9 columns MCOMORBIDITIES expects.
   Using a condensed column set: uniqueid, AD_DGNS, DGNSCD1-DGNSCD5 */
data nhout.mdspre_claim_mj;
  length uniqueid 8.
         AD_DGNS $7.
         DGNSCD1 $7. DGNSCD2 $7. DGNSCD3 $7.
         bene_id $15.
         h_admsndt 4.;
  format h_admsndt date9.;
  /* Patient 1: CHF (428) + metastatic cancer (197xx) */
  uniqueid=1; bene_id='B001'; AD_DGNS='42800';
  DGNSCD1='19700'; h_admsndt='01JAN2015'd; output;
  /* Patient 2: dementia (290) + renal failure (585) */
  uniqueid=2; bene_id='B002'; AD_DGNS='29000';
  DGNSCD1='58500'; h_admsndt='15MAR2015'd; output;
  /* Patient 3: hypertension (401.1) + arrhythmia (427.31) */
  uniqueid=3; bene_id='B003'; AD_DGNS='4011 ';
  DGNSCD1='42731'; h_admsndt='20JUN2015'd; output;
  /* Patient 4: no comorbidities */
  uniqueid=4; bene_id='B004'; AD_DGNS='82000';
  h_admsndt='10SEP2015'd; output;
  /* Patient 5: weight loss (261) + anemia (285.9) */
  uniqueid=5; bene_id='B005'; AD_DGNS='26100';
  DGNSCD1='28590'; h_admsndt='05DEC2015'd; output;
run;

/* ---- Charlson-Elixhauser comorbidity scoring (from MCOMORBIDITIES.sas) ---- */
data conditions;
set nhout.mdspre_claim_mj(keep=uniqueid AD_DGNS DGNSCD1 DGNSCD2 DGNSCD3);

array icd{4} AD_DGNS DGNSCD1 DGNSCD2 DGNSCD3;

length dx1 dx2 dx3 dx4 $25.;
array disease{4} dx1 dx2 dx3 dx4;

do i=1 to 4;
   disease{i}='nopoints';

   if substr(ICD{I},1,3) in('196' '197' '198' '199') then
     disease{i} = 'metastatic_romano';
   else if substr(ICD{I},1,3) in('425' '428') then
     disease{i} = 'chf_romano';
   else if ICD{I} in('40201' '40211' '40291') then
     disease{i} = 'chf_romano';
   else if substr(ICD{I},1,3) = '290' then
     disease{i} = 'dementia_romano';
   else if substr(ICD{I},1,3) in('585' '586') then
     disease{i} = 'renal_elixhauser';
   else if '260' <= substr(ICD{I},1,3) <= '263' then
     disease{i} = 'wtloss_elixhauser';
   else if ICD{I} in('42610' '42611' '42613' '42731' '42760') then
     disease{i} = 'arrhythmia_elixhauser';
   else if substr(ICD{I},1,4) = '2859' then
     disease{i} = 'anemia_elixhauser';
   else if substr(ICD{I},1,4) in('4011' '4019') then
     disease{i} = 'hypertension_elixhauser';
end;
run;

proc sort nodupkey data=conditions;
 by uniqueid dx1 dx2 dx3 dx4;
run;

data combinedcomorbidityscore(keep=uniqueid combinedscore
 hypertension anemia chf renal metastatic dementia wtloss arrhythmia);

set conditions;

array disease{4} dx1 dx2 dx3 dx4;
length wt1 wt2 wt3 wt4 3.;
array weight{4} wt1 wt2 wt3 wt4;

hypertension=0; anemia=0; chf=0; renal=0; metastatic=0;
dementia=0; wtloss=0; arrhythmia=0;

do i=1 to 4;
  weight{i}=0;
  if disease{i} = 'metastatic_romano'      then do; weight{i}=5; metastatic=1; end;
  else if disease{i} = 'chf_romano'        then do; weight{i}=2; chf=1; end;
  else if disease{i} = 'dementia_romano'   then do; weight{i}=2; dementia=1; end;
  else if disease{i} = 'renal_elixhauser'  then do; weight{i}=2; renal=1; end;
  else if disease{i} = 'wtloss_elixhauser' then do; weight{i}=2; wtloss=1; end;
  else if disease{i} = 'arrhythmia_elixhauser' then do; weight{i}=1; arrhythmia=1; end;
  else if disease{i} = 'anemia_elixhauser' then do; weight{i}=1; anemia=1; end;
  else if disease{i} = 'hypertension_elixhauser' then do; weight{i}=-1; hypertension=1; end;
end;

combinedscore=0;
do i=1 to 4;
  combinedscore = combinedscore + weight{i};
end;

run;

proc print data=combinedcomorbidityscore;
  title "MCOMORBIDITIES: Charlson-Elixhauser Combined Scores";
  var uniqueid combinedscore chf dementia renal metastatic
      wtloss arrhythmia anemia hypertension;
run;

/* Merge scores back to the full dataset */
proc sort data=nhout.mdspre_claim_mj out=mdspre_claim_mj;
 by uniqueid;
run;

data nhout.mdspre_claim_com;
 merge mdspre_claim_mj(in=inkeep)
       combinedcomorbidityscore;
 by uniqueid;
 if inkeep;
run;

proc means data=nhout.mdspre_claim_com n mean min max;
  title "Distribution of Charlson-Elixhauser Combined Comorbidity Score";
  var combinedscore;
run;
