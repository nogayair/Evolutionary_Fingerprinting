# Evolutionary Fingerprinting of the Human Functional Connectome

Code accompanying the manuscript **Evolution and Human Neural Individuality**.

This repository contains the analysis pipeline used to test whether regional differences in functional connectome fingerprinting are associated with evolutionary and neurobiological properties of the human cerebral cortex.

The primary analyses were performed in **431 unrelated participants from the Human Connectome Project Young Adult S1200 release**, using two resting-state fMRI sessions acquired on separate days as repeated measurements.

## Overview

For each cortical parcel, we quantified the extent to which its distributed functional connectivity profile could identify an individual across imaging sessions. We then related this parcel-wise neural fingerprint to four complementary cortical measures:

* chimpanzee-to-human and macaque-to-human cortical expansion;
* cortical myelin content indexed by T1w/T2w contrast;
* expression of HAR-BRAIN genes;
* macaque-human functional connectivity homology.

These measures were also combined using principal component analysis to construct a **Composite Evolutionary Index (CEI)** representing their shared spatial pattern.

Spatial associations were evaluated using spherical spin permutations to account for cortical spatial autocorrelation.

## Repository contents

The main reproducibility workflow is contained in:

Evolutionary_Fingerprinting_Reproducibility.ipynb

The notebook performs the final analyses reported in the manuscript, including:

1. loading subject-level REST1 and REST2 functional connectivity matrices;
2. explicit alignment between Schaefer atlas labels and matrix indices;
3. exclusion of limbic parcels;
4. calculation of parcel-wise bidirectional fingerprinting accuracy;
5. calculation of differential identifiability (Idiff);
6. alignment of cortical evolutionary and neurobiological maps;
7. construction of chimpanzee- and macaque-based CEIs;
8. spatial spin-permutation testing;
9. within-network fingerprinting analyses;
10. generation of the principal statistical tables, cortical maps and figures.

The notebook also contains optional sections for reconstructing the bilateral HAR-BRAIN expression map and chimpanzee-to-human cortical expansion map from their upstream source data.

## Data

### Human Connectome Project

Resting-state fMRI data were obtained from the **Human Connectome Project Young Adult S1200 release**.

The original HCP imaging data are **not redistributed in this repository**. Researchers wishing to reproduce the analysis from the source imaging data should obtain the relevant HCP data through the official Human Connectome Project distribution and comply with the applicable HCP Data Use Terms.

The present repository also does not include the subject-level functional connectivity matrices derived from the HCP data.

A separate MATLAB script, provided in this repository, generates the connectivity matrices used as input to the Python analysis pipeline.

The expected directory structure is:

```text
Evo_Fingerprint/
├── subs_unrelated.txt
│
├── Schaefer1000_7/
│   ├── run1/
│   │   ├── <subject>.mat
│   │   └── ...
│   │
│   ├── run2/
│   │   ├── <subject>.mat
│   │   └── ...
│   │
│   └── matrix1017_cortex998_noLimbic_bidirectional_explicitMaps_CEI_final/
│
├── Atlases/
├── Expansion/
├── HAR_expression/
└── AHBA_Data/
```

Each subject-level connectivity matrix is expected to be **1,017 × 1,017**. The first 998 rows and columns correspond to Schaefer cortical parcels represented on the surface, and the remaining 19 correspond to subcortical regions. The analyses in this repository use the cortical portion of these matrices.

## Cortical parcellation

Analyses were performed using the **Schaefer 1,000-parcel atlas** with the seven-network Yeo functional-network assignment.

Two canonical Schaefer labels do not contain vertices in the surface representation used here. The analysis therefore explicitly maps atlas label identities to the compact 998-parcel cortical matrix representation rather than assuming that:

```text
matrix index = atlas label - 1
```

Parcels belonging to the limbic network were excluded from the primary analyses.

## Connectome fingerprinting

Fingerprinting was performed independently for each cortical parcel.

For a given parcel, its connectivity with all other retained cortical parcels constituted its parcel-specific connectivity profile. The parcel's self-connection was excluded.

REST1 profiles were correlated with all REST2 profiles across participants, generating a participant-by-participant similarity matrix for each parcel.

Identification was defined bidirectionally: a participant was counted as successfully identified only when the within-participant correlation was the maximum value in both its corresponding row and column.

Parcel-wise fingerprinting accuracy was calculated as the proportion of participants successfully identified.

A complementary continuous measure, **differential identifiability (Idiff)**, was calculated as the within-participant correlation minus the average corresponding between-participant similarity.

## Evolutionary and neurobiological measures

The primary analyses incorporated four cortical measures.

### Cortical expansion

Chimpanzee-to-human and macaque-to-human cortical expansion maps were mapped to the human cortical surface and averaged within Schaefer parcels.

The **chimpanzee-to-human expansion map** was used in the primary CEI analysis.

The **macaque-to-human expansion map** was used in complementary analyses.

### Cortical myelin

Cortical myelin was indexed using the HCP **MSMAll-aligned T1w/T2w map**, an MRI-based proxy for relative cortical myelin content.

Values were averaged within Schaefer parcels.

### HAR-BRAIN gene expression

Regional expression of the **415 HAR-BRAIN genes** identified by Wei et al. was estimated using transcriptomic data from the Allen Human Brain Atlas.

AHBA data were processed using the `abagen` package.

Five AHBA donors were included:

```text
9861
10021
12876
14380
15697
```

Donor `15496` was excluded because the corresponding source data were unavailable.

Gene-expression values were represented bilaterally in the final Schaefer1000 parcel map used in the analyses.

### Functional connectivity homology

A macaque-human **Functional Homology Index (FHI)** was used to quantify regional similarity in functional-connectivity organization across species.

Higher FHI values indicate greater cross-species functional similarity, whereas lower values indicate greater human-specific differentiation.

## Composite Evolutionary Index

A Composite Evolutionary Index was constructed from:

* HAR-BRAIN expression;
* cortical expansion;
* reversed FHI;
* reversed T1w/T2w myelin.

Each component was standardized across parcels. FHI and myelin were sign-reversed so that larger values consistently represented greater evolutionary differentiation.

Principal component analysis was then applied across parcels, and the first principal component was retained as the CEI.

The primary chimpanzee-based CEI explained approximately **49.1%** of the variance across the four component measures.

A complementary macaque-based CEI explained approximately **51.0%** of the variance.

Both CEIs were based on **938 parcels with complete data across all four component measures**.

## Spatial permutation testing

Statistical significance of spatial correlations was assessed using **10,000 spherical spin permutations**.

The analysis preserves hemisphere assignment while rotating parcel locations on the cortical sphere, generating spatial null distributions that account for cortical spatial autocorrelation.

The primary spin analyses use:

```text
N_SPINS = 10000
SPIN_SEED = 12345
```

Two-sided spin-test p-values were calculated using a plus-one correction.

Where multiple pairwise spatial correlations were evaluated simultaneously, Benjamini-Hochberg false-discovery-rate correction was applied across the relevant tests.

## Within-network fingerprinting

Fingerprinting was additionally calculated using only connections within each of the six retained Yeo networks.

The observed bidirectional identification rates were approximately:

| Network           | Accuracy |
| ----------------- | -------: |
| Frontoparietal    |   100.0% |
| Default mode      |    97.7% |
| Dorsal attention  |    94.9% |
| Ventral attention |    90.5% |
| Visual            |    73.8% |
| Somatomotor       |    63.3% |

The whole-cortex fingerprinting accuracy was approximately **83.8%**.

An edge-count-matched subsampling analysis was additionally performed to confirm that differences between networks were not attributable simply to differences in the number of within-network connections.

## Running the analysis

Set the root directory containing the required input data:

```bash
export EVO_FINGERPRINT_ROOT=/path/to/Evo_Fingerprint
```

Then launch:

```bash
jupyter notebook Evolutionary_Fingerprinting_Reproducibility.ipynb
```

and run the notebook sequentially.

The final workflow generates:

```text
fingerprinting/
    parcel-wise accuracy and Idiff

biological_maps_aligned/
    parcel-aligned evolutionary maps

dscalars/
    cortical CIFTI maps

tables/
    parcel-level data, CEI loadings and statistical results

spin/
    spatial-null distributions and spin indices

figures/
    manuscript-related figures

qc/
    quality-control summaries
```

Large intermediate profile memmaps are generated during fingerprinting but are not required to be permanently retained.

## Software requirements

The analysis was developed in Python and uses packages including:

```text
numpy
pandas
scipy
matplotlib
seaborn
nibabel
h5py
statsmodels
abagen
netneurotools
```

Some map-preparation steps additionally require the **Connectome Workbench** command-line tools.

Exact package versions used for the archived publication release should be provided in the accompanying environment file.

## Reproducing analyses from derived data

Researchers who do not wish to regenerate subject-level connectivity matrices from the HCP source data can reproduce the principal parcel-level statistical analyses using the derived tables and cortical maps distributed with this repository.

These include the final parcel-wise fingerprinting measures, aligned evolutionary metrics, CEI values, CEI loadings and spatial-statistical results.

## Data availability

The source neuroimaging data analysed in this study are available through the **Human Connectome Project Young Adult S1200 release**, subject to the applicable HCP Data Use Terms.

Subject-level HCP imaging data and derived subject-level connectivity matrices are therefore not redistributed with this repository.

Derived parcel-level maps and summary data underlying the reported analyses are provided where redistribution of the corresponding source data permits.

## Code availability

Custom MATLAB and Python code used to generate functional connectivity matrices, calculate parcel-wise connectome fingerprinting, construct the Composite Evolutionary Index, perform spatial permutation analyses and generate the reported figures is available in this repository.

For the final publication, the version of the repository corresponding to the published analysis should additionally be archived in a versioned repository such as Zenodo and cited using its permanent DOI.

## Citation

If you use this code or the derived maps, please cite:

> **[AUTHORS]. [MANUSCRIPT TITLE]. [JOURNAL, YEAR].**

A complete citation will be added following publication.

## Contact

For questions regarding the analysis or code, please contact:

**Noga Yair**
Sagol School of Neuroscience
Tel Aviv University
