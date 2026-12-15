# What does a diabetes model learn from the first day in intensive care?

Five-minute research presentation · Independent PhysioNet eICU Demo benchmark

## 0:00 to 0:45 · Start with a prediction

Imagine two ICU records with the same peak lab glucose. One has a single measurement. The other has repeated bedside checks. Should a model give these records the same score?

Keep that question in mind. Our goal is to predict the diabetes flag recorded in the ICU chart. We give the model information available through the first 24 hours. We leave the diagnosis, treatments and discharge outcomes out of its inputs.

## 0:45 to 1:40 · Make the test difficult

We used the open [PhysioNet eICU Demo](https://doi.org/10.13026/4mxk-na84). This is a separate benchmark from WiDS. We matched stays to their recorded diabetes flag and kept one stay per person. Of 1,786 people, 372 had a positive flag.

A model that always answered no would be right 79% of the time. It would miss every positive. So we measured how well a model ranks people and counted the cases it misses at a specific cutoff.

We held out entire hospitals. Each hospital took a turn in the test group. A separate group helped us decide when to stop training and where to put the cutoff. Every patient contributed exactly one test prediction.

## 1:40 to 2:35 · Build the comparison

We started with age, BMI and peak glucose. Next we gave logistic regression the full set of labs and indicators of which tests were missing. Then we trained a neural network on those same inputs.

We added features that distinguish a wide glucose range from a consistently high reading. We also let the model learn different slopes across the glucose range. We trained three networks with different starting weights and averaged their scores.

We wrote the training loop in base MATLAB. The saved models include the exact preprocessing learned from their training rows. We checked that reloading them reproduced every held-out decision.

## 2:35 to 3:40 · Reveal the comparison

![Day-one hospital holdout](eicu.png)

Read the left panel first. A score of 0.5 is chance. The basic model scored 0.708. Full logistic regression reached 0.802. The ensemble reached 0.816. In a randomly drawn pair with one positive and one negative, the ensemble ranks the positive higher about 82% of the time, with half credit for ties.

We resampled hospitals 500 times and compared both methods on the same patients. The estimated gain over full logistic regression ranged from about 0.002 to 0.027 at the 95% level. That is a small gain. When we let validation loss choose the model in each fold, the result was 0.812, and the interval for that gain included zero.

## 3:40 to 4:30 · Return to the bedside checks

The raw network scored 0.811. We retrained the same architecture without bedside glucose and glucose measurement counts. Its score fell to 0.716. Removing all glucose inputs brought it down to 0.613.

That first drop combines two effects. We took away extra measurements and clues about how often staff checked glucose. We cannot say which caused the drop. A hospital that monitors patients differently could see different performance.

## 4:30 to 5:00 · Count the errors

Point to the black dot on the right. We aimed to catch four out of five positives on validation data. Across held-out hospitals, the ensemble caught 294, missed 78 and raised 419 false alarms. Only 41% of flags were correct.

Our next test would freeze the model and cutoff and evaluate them in an independent hospital system with different testing practices. These results support further research only.

[Methods and reproduction](SOLUTION.md) · [MATLAB training code](trainICU.m) · [Fold results](evidence/folds.csv)
