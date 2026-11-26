# MATLAB-ExperimentalStrainAnalysis-DataProcessingTechniques-Public
Three exercises for an Experimental Stress Analysis class follow an instrumented beam from time-series measurements to a prediction of its structural condition. The data are simulated and illustrate how the applied load affects the interpretation of strain.

## Exercises

| Exercise | MATLAB files | What you will do |
| --- | --- | --- |
| 1. Select load plateaus | [Live Script](Exemplo1Livelink.mlx) · [MATLAB script](Exemplo1_SelecionarPatamares.m) | Plot force and strain, select the stabilized part of each plateau and compare its mean strain with the mean over the whole plateau. |
| 2. Extract features | [Live Script](Exemplo2Livelink.mlx) · [MATLAB script](Exemplo2_ExtrairFeatures.m) | Calculate the mean force, mean strain and strain standard deviation for each window. Fit a linear relationship to the reference training data and calculate the strain residual at the measured force. |
| 3. Classify the beam condition | [Live Script](Exemplo3Livelink.mlx) · [MATLAB script](Exemplo3_ClassificarCondicao%281%29.m) | Train two one-split decision trees. Compare mean strain and the load–strain residual using the same held-out tests and inspect the confusion matrices. |

## Getting started

1. Keep the MATLAB files and CSVs in the same folder. Open the `.mlx` files in the MATLAB Live Editor or run the `.m` scripts in MATLAB. Run the sections in order. The scripts use base MATLAB.
2. Start with Exercise 1 to explore [the simulated signals](sinais_viga_simulados.csv). Adjust `espera_s` and `margemFinal_s` to see how the window boundaries affect the result.
3. Follow the data-version guidance below before running Exercise 2 with [the supplied reference windows](janelas_patamares_referencia.csv). The script writes `features_viga.csv` by default.
4. Run Exercise 3 with [the supplied reference features](features_viga_referencia.csv). To classify the features you produced in Exercise 2, set `usarFeaturesDoGrupo = true` in Exercise 3, using the data-version guidance below.

## Data versions

The supplied Live Scripts and reference feature table describe **two conditions**, the reference beam and a beam with reduced thickness. The reference CSVs have **72 plateaus from 24 tests**. The supplied raw signal CSV comes from an expanded simulation with **48 tests and four conditions**, including section loss, cracking and a loose joint. The same test IDs can denote different conditions across the two versions.

For the binary classification activity, use the supplied `features_viga_referencia.csv`. Use the expanded signals for visual exploration. To run the entire pipeline from raw signals and reproduce the binary exercise, use the original two-condition signal CSV that matches the reference windows and labels. With that matching CSV, set `guardarCSV = true` in Exercise 1 to export `janelas_patamares.csv`, then set `usarJanelasDoGrupo = true` in Exercise 2. For a four-condition pipeline, pair the expanded signals with the corresponding four-condition scripts and reference CSVs.

## Interpreting the results

The residual is the measured mean strain minus the strain expected at the same force. A large residual can indicate a change in structural response, and its cause may require further measurements or inspection. All plateaus from a given test belong to one split, so the same test does not contribute to both training and evaluation.
