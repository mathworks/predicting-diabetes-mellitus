# Does the model recognize diabetes or the way hospitals monitor it?

The three-network ensemble reached **0.816 AUROC** on previously unseen hospital IDs in the open eICU demo. The full logistic model reached 0.802. Removing bedside glucose and test counts from a single network reduced its score by 0.095, a larger change than switching model families.

![Hospital-held-out results and ROC curves](eicu.png)

## Reproduce the experiment

Open this folder in MATLAB. I tested the code on macOS with base MATLAB R2026b. The CPU training loop uses MATLAB matrix operations and needs no additional toolboxes. Allow internet access on the first run.

```matlab
[model,results] = trainICU;
verifyICU
plotICU
```

The first command downloads the three compressed CSVs and license into data/, extracts them and trains five folds. For offline use, put patient.csv.gz, apachePredVar.csv.gz, lab.csv.gz and LICENSE.txt from [PhysioNet](https://physionet.org/content/eicu-crd-demo/2.0.1/#files) in data/. The source also provides SHA256SUMS.txt. Keep the raw data, predictions and weights local.

[Aggregate results](evidence/results.csv) and [all folds](evidence/folds.csv) record the reference run. Each run replaces its files under runs/eicu/. The model.mat file contains the validation-selected models, the fixed ensemble and epoch losses. The evaluation.mat file holds test probabilities, flags, fold assignments and labels. The checks reload both files and replay inference on the correct held-out rows.

```matlab
M = load("runs/eicu/model.mat");
X = loadICU;
[p,flag] = predictICU(M.ensemble,X(1:3,:));  % interface demonstration only
```

For new records, provide a table with the names and units in loadICU. Use numeric NaN for unavailable values. Inference averages the five fold scores and compares with the mean fold cutoff. The demonstration uses known rows. The reported metrics instead use one held-out fold per person. The five-fold average on new people has no independent performance estimate.

## Challenge data and submission status

The team confirmed permission for the separate [WiDS experiment](WIDS.md). Use that experiment for the hackathon and keep this independent eICU benchmark separate. The local overview requires a five-minute presentation and a public code link. Do not publish patient records or predictions. The starter repository belongs to MathWorks.

## Cohort and prediction time

Johnson, A., Pollard, T., Badawi, O., and Raffa, J. (2021). [eICU Collaborative Research Database Demo v2.0.1](https://doi.org/10.13026/4mxk-na84). PhysioNet. This work contains information from that database under the [Open Database License 1.0](https://opendatacommons.org/licenses/odbl/1-0/). The source data retain their own license. The local extraction and transformations are reproducible in loadICU and encodeICU.

Join patient and apachePredVar by unit stay. Among 2,205 labeled stays, keep the lowest labeled stay ID per person, a deterministic choice without assuming chronological order. This leaves 1,786 people with 372 positive APACHE diabetes flags across 186 distinct hospital ID values in the files. The flag records documented status. It cannot establish undiagnosed disease.

Use age, recorded sex, admission BMI, and minima and maxima of nine routine lab measures plus bedside glucose. Count both glucose test types separately. Encode the masked age above 89 as 90. Keep results with offsets from 0 through 1,440 minutes and revision offsets no later than 1,440. Exclude diagnoses, discharge variables, identifiers and the other APACHE fields. This is a retrospective day-one task. A model at the instant of admission could not use these labs.

## What the comparisons measure

* Seed 2026 shuffles hospital IDs across five folds. Rotate one for testing and the next for validation. Fit the other three. No person or hospital ID crosses partitions within a fold.
* Training medians fill missing values. Scale by training standard deviations after filling, clip to five standard deviations and append missing-value flags. Constant columns use scale one. The context network adds glucose range, relative range, peak times BMI and piecewise linear terms at 100, 140, 180 and 240. These are modeling choices.
* Compare logistic regression with age, BMI and peak lab glucose against logistic regression with all raw inputs. Fit two hidden ReLU layers of 32 and 16 units with 20% dropout, binary cross-entropy, manual reverse-mode gradients, global norm clipping at 2, AdamW and cosine decay. Restore the lowest validation loss with patience ten. Average probabilities across three context network seeds.
* The Selected row chooses among both logistic models, raw and context networks and the ensemble by validation log loss. It picked the ensemble in four folds. The two feature removal experiments are excluded from selection. Each method chooses the highest cutoff reaching at least 80% validation sensitivity.
* Pool test predictions for AUROC, average precision, Brier score and log loss. Pool flags for threshold metrics. DeltaLow and DeltaHigh give paired 95% percentile intervals for AUROC differences against full logistic regression over 500 hospital resamples. They condition on fitted predictions and omit model retraining and multiple-comparison uncertainty.

The ensemble gained 0.0138 AUROC over full logistic regression, with an interval of 0.0023 to 0.0266. Its fold AUROCs ranged from 0.793 to 0.870. The validation-selected procedure reached 0.812, with a difference interval of -0.0010 to 0.0233. The latter is compatible with no improvement. Raw network average precision slightly exceeded the ensemble's. Repeated deterministic runs check reproduction, not independent replication. This experiment cannot establish leaderboard rank or clinical utility.

## Training progress and missing-data tests

After trainICU and verifyICU, run `plotProgress` and `stressICU` from the project root. The chart averages dropout-free loss at the end of each epoch across the three ensemble members in each of five folds. All 15 completed the first 15 epochs. Mean validation loss reached its minimum over this interval at epoch 7. Individual saved checkpoints ranged from epochs 5 through 14. The histogram uses held-out predictions at the saved checkpoints.

![Training progress and held-out scores](progress.png)

[Stress tests](evidence/stress.csv) remove recorded values and set corresponding counts to zero on the same real held-out rows. We keep weights and thresholds fixed. Removing bedside glucose cut sensitivity from 79.0% to 41.1%. Removing all glucose lowered it to 8.6%. These are simulated outages, distinct from the retraining experiments. Do not interpret scores from sparse records as reliable. The inference function rejects empty batches, missing columns, blank rows and infinite values. It still accepts partially missing inputs.
