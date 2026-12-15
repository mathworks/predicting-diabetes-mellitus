# WiDS 2021 | Predicting diabetes in intensive care

This is the MATLAB hackathon experiment using the WiDS Datathon 2021 training and unlabeled CSVs. It predicts the recorded diabetes flag after the first ICU day. It cannot establish undiagnosed diabetes. This is a retrospective research project.

![Training and held-out performance](wids.png)

## Reproduce

Use base MATLAB R2026b. The code uses CPU matrix operations without external toolboxes. Obtain access through the [WiDS 2021 data page](https://www.kaggle.com/competitions/widsdatathon2021/data) under its [competition rules](https://www.kaggle.com/competitions/widsdatathon2021/rules). The team confirmed separate hackathon permission for this run. That does not grant rights to others. Do not redistribute the records, individual scores or weights.

1. Place TrainingWiDS2021.csv and UnlabeledWiDS2021.csv in data/ under the project. Individual Kaggle .csv.zip downloads also work. The dictionary is only a field reference.
2. From the project folder run `runWiDS`. This replaces artifacts under runs/wids/ and regenerates wids.png. To repeat verification and plotting without training, use `verifyWiDS; plotWiDS; plotReview`.
3. Look in runs/wids/ for the fitted model, epoch losses, per-fold and pooled results, glucose audit and predictions.csv. The predictions file pairs encounter_id with a diabetes_mellitus score in original row order. No submission is sent.

For inference on another matching CSV, keep the same field names and units.

```matlab
M = load("runs/wids/reviewModel.mat");
X = loadICU("data/UnlabeledWiDS2021.csv");
report = predictWiDS(M.model,X);
```

## Data and evaluation

The training CSV has 130,157 encounters and 28,151 positive labels across 204 hospital IDs. The 10,234 unlabeled encounters are reserved for inference. No accuracy estimate is available for them. These records come from the WiDS 2021 release of MIT GOSSIS data. The earlier eICU Demo experiment and its timestamped model remain separate.

We use 44 numeric inputs including age, BMI, sex, vital signs, lab ranges, APACHE measurements and procedural indicators. We exclude row numbers, identifiers, diagnosis codes and the target. The first-hour and day-one extrema are summaries. They cannot reconstruct individual lab timestamps. We compute changes in the extrema across these nested windows. The model also uses daily glucose range, relative range, peak times BMI and piecewise linear glucose terms with knots at training peak quartiles and the 90th percentile. This avoids depending on assumed glucose units.

Seed 2026 allocates hospital IDs to five folds. For each test fold the next fold provides validation and three folds provide training. Training medians fill missing values. Scale using training standard deviations, clip to five standard deviations and append missingness flags. IDs never enter the feature matrix. Unique encounter IDs do not establish unique patients across hospitals.

The two hidden layers have 32 and 16 ReLU units. MATLAB computes gradients by hand with dropout, clipped AdamW updates and cosine decay. Save the lowest validation log loss checkpoint, with ten epochs of patience. Compare three independent starts averaged on probabilities with single networks and logistic regression. The basic logistic model uses age, BMI and maximum day-one glucose. The full logistic model uses all raw features. The routine ablation removes the first-hour glucose pair. The no-glucose model excludes all glucose inputs.

The Selected method minimizes validation log loss among both logistic models, raw and context networks and the ensemble in each fold. Each cutoff retains at least 80% validation sensitivity. Use pooled held-out scores for ranking metrics and pooled fold-specific flags for decisions. DeltaLow and DeltaHigh give 95% paired intervals for AUROC differences against full logistic regression using 500 hospital resamples with fixed predictions. These do not capture retraining or multiple-comparison uncertainty.

For new records predictICU averages the five selected fold scores and uses the mean cutoff. The reported cross-validation metrics use only the single held-out fold model for each encounter. The five-fold average requires independent validation. Hospital practice patterns and missing tests can carry information about prior clinical decisions.

## Results

The three-network ensemble won all five validation comparisons. It achieved 0.8462 pooled AUROC, 0.5881 average precision and 0.1212 Brier score. Full logistic regression scored 0.8192 AUROC. The paired gain was 0.0269 with a 95% interval of 0.0250 to 0.0291. A single raw network scored 0.8442 and a single context network scored 0.8441. We found no clear ranking advantage for the extra features alone. Removing all glucose predictors reduced network AUROC to 0.7364.

At the validation cutoffs the ensemble detected 22,410 positives, missed 5,741 and issued 25,861 false alarms. Sensitivity was 79.6%, specificity 74.6% and precision 46.4%. These results include forced decisions for all rows. In 7,652 encounters missing every glucose field, only 39 of 464 positives were flagged. The model caught 80.8% of positives where glucose was recorded. These groups have different prevalence and case mix.

The local review.csv and predictWiDS preserve scores for analysis but withhold decisions for records without glucose. The saved predictions.csv contains scores for every row. Keep both files private. No independent labels were available to score these predictions. The presentation is in WIDS-TALK.md.

## When glucose is missing

![Cost of prioritizing incomplete records](review.png)

The source has five glucose fields. Missing means all five are absent. We cannot recover patient measurements from those rows. Training median imputation and missingness indicators remain internal to the score. No estimated value is presented as a measured glucose reading.

Run `trainReview; verifyWiDS; plotReview` to update an existing WiDS run. The training script compares the original ensemble with ridge logistic regression trained on missing-glucose encounters and a network trained on all training encounters without glucose predictors. The network uses missing-glucose validation rows for early stopping. The ensemble ranked best on each validation fold. On the held-out subgroup, pooled AUROCs were 0.712, 0.694 and 0.694 respectively. The review model therefore keeps the original probabilities. This follow-up reuses the existing hospital splits after identifying the weakness. It needs independent confirmation.

The new reviewTier field sorts incomplete records for research review. The highest tier uses the upper tenth of validation scores among rows missing glucose. Including Elevated expands to the upper quarter. Including Expanded uses the highest threshold retaining at least 80% of missing-glucose validation positives. Actual holdout counts vary. Standard means lower review priority and still receives no binary decision. The global cutoff below is a retrospective comparison. Earlier software already withheld binary decisions for this group.

| Cumulative review scope | Records | Positives out of 464 | Negatives | Positive share |
|---|---:|---:|---:|---:|
| Global cutoff | 141 | 39 | 102 | 27.7% |
| Highest | 799 | 139 | 660 | 17.4% |
| Highest and Elevated | 1,929 | 242 | 1,687 | 12.5% |
| Through Expanded | 4,141 | 383 | 3,758 | 9.2% |
| All incomplete records | 7,652 | 464 | 7,188 | 6.1% |

For new rows predictWiDS uses the mean of the five fold cutoffs for each tier. Use reviewModel.mat for these thresholds. The older model.mat returns Unranked on missing rows. review_methods.csv reports the candidates and paired hospital intervals against the original score on the incomplete subgroup. No tier is a clinical diagnosis.
