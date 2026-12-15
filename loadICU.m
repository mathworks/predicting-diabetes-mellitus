function [X,y,site,events] = loadICU(file)
% One row per encounter. Only named numeric predictors cross the input boundary.
labs = ["glucose","bun","creatinine","sodium","potassium","hgb","wbc","platelets","albumin"];
if nargin
    opts = detectImportOptions(file,TextType="string");
    if all(ismember(["Category","Description","Example"],opts.VariableNames))
        error("ICU:Dictionary","This file describes fields. Use an authorized patient CSV instead.")
    end
    opts.VariableNames = cellstr(replace(string(opts.VariableNames),"d1_hemaglobin_","d1_hgb_"));
    names = ["age","bmi","d1_"+labs+"_min","d1_"+labs+"_max", ...
        "h1_glucose_min","h1_glucose_max"];
    extra = ["height","weight","elective_surgery","pre_icu_los_days","arf_apache", ...
        "glucose_apache","d1_sysbp_max","d1_diasbp_min","d1_sysbp_min", ...
        "d1_heartrate_max","d1_heartrate_min","d1_hco3_min","d1_hco3_max", ...
        "d1_calcium_min","d1_spo2_min","d1_temp_max","d1_lactate_max", ...
        "d1_inr_max","d1_bilirubin_max","ventilated_apache","gcs_motor_apache"];
    names = [names intersect(extra,string(opts.VariableNames),"stable")];
    opts = setvartype(opts,names,"double");
    opts = setvartype(opts,"gender","string");
    opts.SelectedVariableNames = [names "gender" intersect(["encounter_id","hospital_id","diabetes_mellitus"],string(opts.VariableNames))];
    T = readtable(file,opts);
    events = table;
    X = T(:,names);
    X.female = sexIndicator(T.gender);
    y = [];
    site = [];
    if ismember("diabetes_mellitus",string(T.Properties.VariableNames))
        y = T.diabetes_mellitus;
        site = T.hospital_id;
        assert(numel(unique(T.encounter_id))==height(T))
    end
    return
end

base = "https://physionet.org/files/eicu-crd-demo/2.0.1/";
if ~isfolder("data"), mkdir data; end
for name = ["patient.csv.gz","apachePredVar.csv.gz","lab.csv.gz","LICENSE.txt"]
    path = fullfile("data",name);
    if ~isfile(path)
        websave(path+".part",base+name,weboptions(Timeout=180));
        movefile(path+".part",path);
    end
    if endsWith(name,".gz"), gunzip(path,"data"); end
end
P = readtable("data/patient.csv",TextType="string");
A = readtable("data/apachePredVar.csv");
T = innerjoin(P,A(:,["patientunitstayid","diabetes"]),Keys="patientunitstayid");
T = sortrows(T,"patientunitstayid");
assert(~any(ismissing(T.uniquepid)))
[~,keep] = unique(T.uniquepid,"stable");
T = T(keep,:);
y = T.diabetes;
site = T.hospitalid;
age = str2double(replace(string(T.age),"> 89","90"));
bmi = T.admissionweight ./ (T.admissionheight/100).^2;
bmi(~isfinite(bmi) | bmi<=0) = NaN;
X = table(age,bmi);
X.female = sexIndicator(T.gender);

opts = detectImportOptions("data/lab.csv");
opts.SelectedVariableNames = ["patientunitstayid","labname","labresult","labresultoffset","labresultrevisedoffset","labmeasurenamesystem"];
opts = setvartype(opts,["labname","labmeasurenamesystem"],"string");
L = readtable("data/lab.csv",opts);
[found,row] = ismember(L.patientunitstayid,T.patientunitstayid);
valid = found & L.labresultoffset>=0 & L.labresultoffset<=1440 & ...
    L.labresultrevisedoffset<=1440 & isfinite(L.labresult);
if nargout>3
    g = found & ismember(L.labname,["glucose","bedside glucose"]) & ...
        L.labmeasurenamesystem=="mg/dL" & isfinite(L.labresult) & L.labresult>0;
    events = table(row(g),L.labresultoffset(g),L.labresultrevisedoffset(g), ...
        L.labresult(g),T.hospitaladmitoffset(row(g)), ...
        VariableNames=["Encounter","Minute","Revised","Glucose","HospitalStart"]);
end
source = ["glucose","BUN","creatinine","sodium","potassium","Hgb","WBC x 1000","platelets x 1000","albumin","bedside glucose"];
for j = 1:numel(source)
    use = valid & L.labname==source(j);
    keys = [labs "bedside_glucose"];
    prefix = "d1_"+keys(j);
    X.(prefix+"_min") = accumarray(row(use),L.labresult(use),[height(T) 1],@min,NaN);
    X.(prefix+"_max") = accumarray(row(use),L.labresult(use),[height(T) 1],@max,NaN);
    if contains(prefix,"glucose")
        X.(prefix+"_count") = accumarray(row(use),1,[height(T) 1]);
    end
end
end

function x = sexIndicator(s)
s = lower(string(s));
x = nan(size(s));
x(s=="female" | s=="f") = 1;
x(s=="male" | s=="m") = 0;
end
