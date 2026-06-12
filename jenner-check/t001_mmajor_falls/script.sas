/* Caller for MMAJOR macro from MMAJOR.sas
   Creates a mock fall claims dataset with ICD-9 codes then
   invokes MMAJOR to classify major injury falls (fractures,
   dislocations, head injuries, subdural hematomas).
   Source: sanghavi-lab/nhc_falls/MMAJOR.sas */

/* nhout is available in work; build mock input with ICD-9 codes MMAJOR expects */
data nhout.mdspre_claim_iss;
  length uniqueid 8.
         AD_DGNS $7.
         DGNSCD1-DGNSCD25 $7.
         DGNSECD1-DGNSECD12 $7.;
  /* fracture of femur - major injury */
  uniqueid=1; AD_DGNS='82000'; output;
  /* dislocation of hip - major injury */
  uniqueid=2; AD_DGNS='83500'; output;
  /* closed fracture skull - major injury */
  uniqueid=3; AD_DGNS='80000'; output;
  /* subdural hematoma - major injury */
  uniqueid=4; AD_DGNS='8522 '; output;
  /* sprain ankle - NOT major injury */
  uniqueid=5; AD_DGNS='84500'; output;
  /* hypertension - NOT major injury */
  uniqueid=6; AD_DGNS='4011 '; output;
  /* CHF - NOT major injury */
  uniqueid=7; AD_DGNS='42800'; output;
  /* head injury - intracranial (850-854 range) */
  uniqueid=8; AD_DGNS='85010'; output;
run;

/* ---- MMAJOR macro definition (from MMAJOR.sas) ---- */
%MACRO MMAJOR(input,output);

data nhout.&output.;
set nhout.&input.;

array icd{38}
   AD_DGNS DGNSCD1-DGNSCD25 DGNSECD1-DGNSECD12;

length dx1-dx38 $25. majorinjury 3.;
array disease{38}
  dx1-dx38;

majorinjury=0;

do i=1 to 38;
   disease{i}='nonmajor';
   if '800' <= substr(ICD{I},1,3) <= '829' then do;
     disease{i} = 'fracture'; majorinjury=1;
   end;
   else if '830' <= substr(ICD{I},1,3) <= '839' then do;
     disease{i} = 'dislocation'; majorinjury=1;
   end;
   else if '850'<=substr(ICD{I},1,3)<= '854' or
           '803'<=substr(ICD{I},1,3)<= '804' and
           ('2'<=substr(ICD{I},4,1)<='6' or
            substr(ICD{I},4,2) in ('11' '12')) then do;
     disease{i} = 'headinjury'; majorinjury=1;
   end;
   else if substr(ICD{I},1,4) in('8522' '4321') then do;
     disease{i} = 'subduralhermatoma'; majorinjury=1;
   end;
end;
run;

proc freq data=nhout.&output.;
   tables majorinjury / missing;
run;

%Mend MMAJOR;

/* Call the macro */
%MMAJOR(mdspre_claim_iss, mdspre_claim_mj)

/* Print results for verification */
proc print data=nhout.mdspre_claim_mj(keep=uniqueid AD_DGNS majorinjury);
  title "MMAJOR: Major Injury Fall Classification Results";
run;
