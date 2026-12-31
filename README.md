# Green hydrogen with a reversible fuel cell

One PEM stack that makes hydrogen from spare solar power and turns it back into electricity at night. The project models it at three levels, from microseconds to a full year, and finds the cheapest design for four cities. Built in MATLAB, Simulink and Simscape (R2019b). Based on [MathWorks challenge project 204](https://github.com/mathworks/MATLAB-Simulink-Challenge-Project-Hub/tree/main/projects/Green%20Hydrogen%20Production).

![Study](results/study.png)

## Main results

Cheapest design that delivers at least 95% of 20 kg of hydrogen a day and 99% of a 30 kW site load, with 2023 weather. Costs are USD per kg of hydrogen, after crediting the site load at the grid price.

| Design | Berlin | Madrid | Alexandria | Aswan |
|---|---|---|---|---|
| Grid only | 7.77 | 7.76 | 7.74 | 7.73 |
| Solar and grid | **7.11** | **5.70** | **5.30** | **4.79** |
| Off-grid, battery | 57.73 | 17.59 | 10.61 | 7.84 |
| Off-grid, reversible cell | 48.95 | 23.83 | 18.67 | 15.30 |
| Off-grid, both | 42.93 | 16.37 | 11.24 | 8.43 |

- **A small solar plant plus the grid is cheapest everywhere.**
- **The reversible cell pays off only where winter is hard.** Combined with a battery it lowers off-grid cost in Berlin by 26% and in Madrid by 7%. In Egypt a battery alone is cheaper.
- **The reason is efficiency.** Turning power into hydrogen and back keeps under half of the energy (49% in the stack alone).
- **Hydrogen from the grid is not green.** At 0.4 kg CO2 per kWh it causes about 20 kg of CO2 per kg of hydrogen.
- Making hydrogen takes 50 to 52 kWh per kg, including pumps and converters.

### What this suggests

- Industry: use reversible cells for seasonal storage at sites with weak winter sun, not for daily storage.
- Government: count grid electricity when labelling hydrogen as green, and support solar plants beside electrolysers.

## The three models

| Model | Time step | Answers |
|---|---|---|
| `simulate_microgrid.m` | 1 hour, 1 year | Size, cost, supply. Runs hundreds of designs at once |
| `day_model.slx` | 1 minute, days | Stack heat, tank pressure, control. Uses a custom Simscape cell |
| `inverter_model.slx` | 2 microseconds | Three-phase switching, current control, distortion |

![Three days](results/days.png)
![Inverter](results/inverter.png)

## Checks

- The cell obeys energy conservation and Faraday's law, and the hydrogen balance closes over the year.
- Over three days, the hourly model and Simscape differ by at most 1.7% in hydrogen and 0.4 °C RMS in stack temperature.
- The switched inverter follows its command within 0.3%, with 1.0% current distortion (harmonics 2 to 50).

## Run it

```matlab
run_tests      % all checks, about 1 min
run_study      % four cities, about 2 min with 4 workers
```

Needed: Simulink, Stateflow (for MATLAB Function blocks) and Simscape. Parallel Computing Toolbox makes `run_study` faster.

## Limits

- Cell values are typical of published PEM data, not fitted to one product. Ageing is not modelled.
- Prices are assumed and equal in all cities. The reversible stack is assumed to cost 25% more than an electrolyser.
- The search uses a fixed list of sizes, so the best design is approximate.
- Grid CO2 counts only yearly imports above what the site load would use anyway. This credits solar power used by the load.
- The three models are separate and checked against each other. They do not run together.

## Data and licence

Weather: [NASA POWER](https://power.larc.nasa.gov/) hourly data, obtained from the NASA Langley Research Center (LaRC) POWER Project funded through the NASA Earth Science/Applied Science Program. Code: [MIT](LICENSE).
