# Timestamped glucose model

This is the eICU research model. See [WiDS](WIDS.md) for the separate hackathon experiment. The earlier day-one model remains the baseline in [SOLUTION.md](SOLUTION.md). Both use the [PhysioNet eICU Demo v2.0.1](https://doi.org/10.13026/4mxk-na84) under ODbL 1.0. See SOLUTION.md for attribution, dependencies and the WiDS use restriction.

![Learning and hospital tests](glucose.png)

## Run in MATLAB R2026b

Extract the package, change to its directory and run the example. The first call downloads the public tables if needed. The example checks the interface using known records. It is unsuitable for estimating accuracy.

```matlab
M = load("GlucoseModel.mat");
[X,~,~,events] = loadICU;
R = predictGlucose(M.model,X,events);
disp(R(1:10,:))
```

To rebuild from scratch, run these commands. Training replaces the local weights. The tests reload and compare predictions for each hospital fold.

```matlab
trainICU;
verifyICU
trainGlucose;
verifyGlucose
plotGlucose
```

## Input contract

The cutoff is 24 hours after ICU admission. Provide X with the exact day-one predictors produced by loadICU. Build all lab summaries only from results and revisions available by this cutoff. The events table uses numeric columns in this order.

| Column | Meaning |
|---|---|
| Encounter | One-based row number in X. Remap if subsetting or reordering X. |
| Minute | Minutes since ICU admission, negative before admission |
| Revised | Result revision minute on the same clock |
| Glucose | Positive blood or bedside glucose in mg/dL |
| HospitalStart | Hospital admission minute on the same clock |

The original clinical dates remain deidentified. The pipeline uses observed minute offsets. It adds up to 24 hours of earlier measurements from the same hospital stay. Simultaneous readings collapse to their median. Features include median glucose before ICU entry, during hours 0 to 6 excluding hour 6, and during hours 6 to 24 inclusive, plus overall median, elapsed span and last minus first glucose. No values after hour 24 enter these features.

## Results and limitations

There were 1,915 pre-ICU and 7,058 ICU time points. The earlier window added coverage for 82 people. The predictor returns a missing score and an explicit message when no eligible glucose is available. This affected 119 people, including eight with recorded diabetes.

On the same 1,667 covered patients, the previous and updated models scored 0.814 and 0.825 AUROC. The update caught 291 of 364 positives and raised 387 false alarms, compared with 294 and 416 previously. The threshold targets 80% sensitivity on validation records. For comparison only, forcing predictions for all 1,786 gives an AUROC gain of 0.0091 with a 95% paired hospital bootstrap interval of -0.0004 to 0.0191. This interval includes zero. The folds were reused during model development. Independent confirmation is still needed.

[Metrics](evidence/timeline.csv) use held-out predictions from three networks per fold. The first two rows include forced predictions. The last two use only covered patients. The saved predictor averages all five fold models and their thresholds for new records. These exact averaged predictions have no independent test estimate. Use this package for research only.
