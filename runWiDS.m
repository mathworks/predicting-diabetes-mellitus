function runWiDS
% Train, replay held-out scores, predict unlabeled encounters and graph results.
for stem = ["TrainingWiDS2021","UnlabeledWiDS2021"]
    file = fullfile("data",stem+".csv");
    if ~isfile(file) && isfile(file+".zip")
        unzip(file+".zip","data")
    end
    assert(isfile(file),"Missing %s. See WIDS.md for the authorized download steps.",file)
end
trainICU("data/TrainingWiDS2021.csv");
trainReview
verifyWiDS;
plotWiDS
plotReview
end
