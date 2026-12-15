59 samples: 38 reach pressure within 30s, 21 stay calm

| candidate | metric | max % RAM | need GB | reserve GB | false-ok | false-no |
|---|---|---|---|---|---|---|
| level only | rss | - | 0 | 0 | 5/38 | 0/21 |
| old default (RSS) | rss | 80 | 4 | 0 | 5/38 | 0/21 |
| RSS, 100% | rss | 100 | 4 | 0 | 5/38 | 0/21 |
| footprint, 80% | footprint | 80 | 4 | 0 | 0/38 | 21/21 |
| footprint, 100% | footprint | 100 | 4 | 0 | 0/38 | 21/21 |
| footprint, 120% | footprint | 120 | 4 | 0 | 0/38 | 21/21 |
| footprint, 140%, reserve 3 | footprint | 140 | 4 | 3 | 0/38 | 12/21 |
| footprint, 150%, reserve 3 | footprint | 150 | 4 | 3 | 0/38 | 10/21 |
| footprint, 120%, need 2 | footprint | 120 | 2 | 3 | 0/38 | 21/21 |
| footprint, 120%, need 6 | footprint | 120 | 6 | 3 | 0/38 | 21/21 |
| footprint, 120%, reserve 2 | footprint | 120 | 4 | 2 | 0/38 | 21/21 |
| footprint, 120%, reserve 3 | footprint | 120 | 4 | 3 | 0/38 | 21/21 |
| footprint, 120%, reserve 4 | footprint | 120 | 4 | 4 | 0/38 | 21/21 |
| **chosen**: footprint, 160%, reserve 3 | footprint | 160 | 4 | 3 | 0/38 | 9/21 |
| footprint, 160%, need 6, reserve 3 | footprint | 160 | 6 | 3 | 0/38 | 18/21 |
| footprint, 160%, need 2, reserve 3 | footprint | 160 | 2 | 3 | 5/38 | 0/21 |
| footprint, 160%, reserve 4 | footprint | 160 | 4 | 4 | 0/38 | 17/21 |
| footprint, 180%, reserve 3 | footprint | 180 | 4 | 3 | 0/38 | 9/21 |
