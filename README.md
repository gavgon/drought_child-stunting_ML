# Drought, Agriculture, and Geography: 
## Can we predict childhood stunting in Sub-saharan Africa to decide where to send aid?

### Final Project: Introduction to Data Science for Public Policy

#### Abhinav Dutt, Gavin Gondalwala, & Zheng Gu

#### Associated Github Repo: [gavgon/drought_child-stunting_ML](https://github.com/gavgon/drought_child-stunting_ML)

## Overview
### Repo Overview
Tracking progress for the Introduction to Data Science for Public Policy final project on drought exposure and child stunting.

### Project Overview
This project aims to address a policy question of if food aid can be distributed to mitigate childhood stunting solely based on the observable factors of drought exposure, crop coverage, and geography which a planner would have. It ultimately finds that these factors predict stunting no better than the sample average. 

## Repo Contents
The top level documents included in this repo are: 

- **README.md**

- **[drought_child-stunting_report.html](https://github.com/gavgon/drought_child-stunting_ML/blob/main/drought_child-stunting_report.html)**: The final report, detailing motivation, methodology, results, discussion, and references.

- **[Drought_and_Child_Stunting_Slides.pptx](https://github.com/gavgon/drought_child-stunting_ML/blob/main/Drought_and_Child_Stunting_Slides.pptx)**: The final report powerpoint presentation.

- **[Drought_and_Child_Stunting_Slides.pdf](https://github.com/gavgon/drought_child-stunting_ML/blob/main/Drought_and_Child_Stunting_Slides.pdf)**: The final report presentation as a PDF.

- **[drought_child-stunting_report.qmd](https://github.com/gavgon/drought_child-stunting_ML/blob/main/drought_child-stunting_report.qmd)**: The Quarto document which produces the report.

- **[data_codebook_drought_exposure_and_child_stunting_ssa.md](https://github.com/gavgon/drought_child-stunting_ML/blob/main/data_codebook_drought_exposure_and_child_stunting_ssa.md)**: A codebook detailing the variables included in our final model, as well as legacy variables from previous models.

- **.gitignore**: Instructing Git to not track changes to supporting files.

Aside from the top level documents, the repo is organized with the following folders.

- **[project_resources](https://github.com/gavgon/drought_child-stunting_ML/tree/main/project_resources)**: Contains the final model specifications and data extraction scripts.

  - **data_script_survey.R**: The original data extraction script which pulls DHS data using the package `rdhs`, creates the original exposure windows (now unused due to a planner not having individual child information in advance), and joins SPEI and MapSPAM data. This script creates 'kids_merged.rds', the base merged dataset the rest of the project builds on.
  
  - **data_script_cluster.R**: The revised, *entirely author written*, data script which produces `clusters.rds` from `kids_merged.rds`. This script is what our final model is based on, as the data generated from `data_script_survey.R` was individual level, and not useful in our final model.
  
  - **ML_KNN_script.R**: The final machine learning script with a KNN imputation recipe and country groupings.
  
  - **final_project_outline.html**: An initial project results write up where we gathered results, brainstormed initial interpretations, and sought to look for a regional result.
  
  - **variance_script.R**: A script created to investigate why our results were null -- leading us to believe that cluster-level variation had significant sampling noise.

- **[background_materials](https://github.com/gavgon/drought_child-stunting_ML/tree/main/background_materials)**

  - **DHS_codebook.pdf**: The DHS-7 codebook, used by the authors to construct variables in `data_script_survey.R`.
  
  - Literature
    - **Salim-Ahmed-Salim_2026_Stunting.pdf**: Used to inform nutrition windows for the model and motivate the project.
  
    - **de-onis_Maternal Child-Nutrition- 2016.pdf**: Used to gain understanding of stunting and global standards.
    
    - **global-nutrition-targets.pdf**: Used to motivate the project and understand nutrition and stunting.
    
    - **Vicente-Serrano_Drought-Index.pdf**: Used to select SPEI as our drought index and understand where to place drought cutoffs in windows.
    
    - **tibshirani-1996.pdf**: Used as methodological inspiration for LASSO as opposed to Ridge regression.
    
    - **cooper-et-al-2019-mapping-the-effects-of-drought-on-child-stunting.pdf**: Used as inspiration for how to spatially compare the data relative to stunting.

- **[legacy_resources](https://github.com/gavgon/drought_child-stunting_ML/tree/main/legacy_resources)**: Contains legacy resources from previously attempted models which had already been committed to Github and outlines.
  
  - **ML_KNN_script_bad.R**: A machine learning script which largely failed due to stratification
  
  - **ML_script_median.R**: A machine learning model which was rejected in favor of KNN imputation which imputed data from more similar clusters.
  
  - **final_project_outline.html**: A draft of the final project report.
  
  - **final_project_outline.qmd**: The Quarto document which produced the draft final project report.
  
  - **stretch_assignment07.qmd**: Class stretch exercise where data visualizations were originally created, models were tried and rejected, and more exploratory data analysis was tried.
  
  - **[project_proposal](https://github.com/gavgon/drought_child-stunting_ML/tree/main/legacy_resources/project_proposal)**
    
    - **gavin_eda.qmd**: Exploratory data analysis conducted during the proposal phase
    
    - **project-proposal-2.pdf**: The official project proposal.
    
    - **project-proposal-2.qmd**: The Quarto document which produces the proposal.

## How to Reproduce the Analysis

## Data
- DHS data is restricted. In order to access DHS data, apply through [DHS](https://dhsprogram.com/), including the countries and GPS files in your request. Once approved, install the package `rdhs` and load your username in `data_script_survey.R` to replicate our results.

- SPEI data is able to be freely downloaded from the [SPEI database](https://spei.csic.es/database.html). Place it in the data folder.

- MapSpam 2020 data is able to be freely downloaded from [IFPRI](https://dataverse.harvard.edu/dataset.xhtml?persistentId=doi:10.7910/DVN/SWPENT). Once the whole dataverse is downloaded and unzipped, place it in the data folder.


### Running the Code
Open `drought_child-stunting_ML.Rproj` in RStudio, then run the scripts in `project_resources` in this order:

1. `data_script_survey.R`
2. `data_script_cluster.R`
3. `ML_KNN_script.R`
4. `variance_script.R`
5. Render `drought_child-stunting_report.qmd`

## Further Inquiries
For questions, please contact the authors:

- Gavin Gondalwala: gag103@georgetown.edu

- Zheng Gu: zg252@georgetown.edu

- Abhinav Dutt: ad2165@georgetown.edu



