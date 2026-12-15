# When 93% accuracy hides 425 missed cases

Five-minute WiDS 2021 presentation

## 0:00 to 0:45 · Ask the audience

Would you trust a model that gets 93 out of 100 answers right?

We found that exact result in one group of ICU encounters. Yet the model missed 425 of the 464 recorded diabetes cases in that group. Keep that number in mind as we look at the overall performance.

Our goal was to identify recorded diabetes using information available through the first ICU day. We did not attempt to establish a new diagnosis.

## 0:45 to 1:45 · Explain the test

The WiDS 2021 training file contains 130,157 encounters from 204 hospital IDs. Just over one in five encounters has a positive label.

We wanted to know how well a model could transfer to a hospital it had never seen. We split hospitals into five groups. In each round three groups supplied training records, one supplied validation records and one tested the finished model. Every encounter got one held-out prediction.

We used 44 predictors. Two encounters were blank under our first feature selection. Adding vital signs and other measurements gave us usable inputs for both. We estimated missing values from training data and let the model see which measurements were absent.

## 1:45 to 2:45 · Show the training graph

![Training and hospital evaluation](wids.png)

On the left, the green line shows training error. The orange line shows error on the validation hospitals. The orange line levels off even as training error continues falling. We kept the weights from each network's lowest validation error.

We wrote the optimizer and backpropagation in MATLAB. We compared logistic regression with a two-layer neural network. We also measured how far the glucose range expanded between the first hour and the first day. We trained three networks from different starting weights and averaged their scores.

## 2:45 to 3:45 · Read the right panel

A score of 0.5 means chance ranking. Logistic regression with the full input set reached 0.819. The averaged networks reached 0.846. We resampled whole hospitals 500 times. The estimated gain ranged from 0.025 to 0.029 at the 95% level.

Where did the improvement come from? A single network already scored 0.844. Adding the glucose range features alone barely moved that number. Removing all glucose measurements dropped the score to 0.736.

The black point represents our cutoffs. We aimed to catch four out of five positives on validation records. On unseen hospitals we caught 79.6% and raised 25,861 false alarms.

## 3:45 to 5:00 · Reveal the missing group

The group from the opening question had no glucose measurement in any of the available fields. There were 7,652 such encounters. Few had a positive label, so predicting almost everyone negative looked accurate. The model caught only 8.4% of the positives in that group. Where glucose was recorded, it caught 80.8%.

![Missing glucose review tradeoff](review.png)

We tried a separate model trained only on incomplete records and a network trained without glucose. Neither beat the original ensemble at ranking these cases. So we kept the scores and changed how we prioritize review.

Start with the highest tier. Reviewing 799 records would bring 139 positives into view. Expanding to 4,141 records would cover 383 positives, alongside 3,758 negatives. This is a tradeoff between workload and coverage. We still withhold yes-or-no decisions when all five glucose fields are missing.

All 10,234 unlabeled records received scores. We need independent labels to test them.

[Reproduction guide](WIDS.md) · [Training code](trainICU.m)
