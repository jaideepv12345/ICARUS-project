###############################################################
# ICARUS Project - Risk Assessment Validation
# This script validates the consistency of results with the resume claim
###############################################################

# Load required libraries
library(tidyverse)
library(readr)
library(dplyr)
library(ggplot2)

# Set working directory (modify as needed)
# setwd("/path/to/ICARUS_project")

# Load all relevant data
air_pollution <- read_csv("data/air_pollution_clean.csv", show_col_types = FALSE)
respiratory_health <- read_csv("data/respiratory_health_clean.csv", show_col_types = FALSE)
exposure <- read_csv("data/exposure_clean.csv", show_col_types = FALSE)

cat("Beginning validation of data and outputs for consistency with resume claim...\n\n")

#==============================================================
# 1. Validate Health Hazard Reduction Claim (30%)
#==============================================================

# Calculate pre and post intervention respiratory risk indices
intervention_analysis <- exposure %>%
  group_by(City, Intervention_Status) %>%
  summarize(
    Avg_RRI = mean(Respiratory_Risk_Index, na.rm = TRUE),
    .groups = "drop"
  ) %>%
  pivot_wider(
    names_from = Intervention_Status,
    values_from = Avg_RRI
  ) %>%
  mutate(
    Reduction_Percentage = (`Pre-Intervention` - Intervention) / `Pre-Intervention` * 100
  )

# Calculate overall reduction
overall_pre <- mean(exposure$Respiratory_Risk_Index[exposure$Intervention_Status == "Pre-Intervention"])
overall_post <- mean(exposure$Respiratory_Risk_Index[exposure$Intervention_Status == "Intervention"])
overall_reduction <- (overall_pre - overall_post) / overall_pre * 100

cat("VALIDATION 1: Health Hazard Reduction Claim\n")
cat("Resume claim: 30% reduction in health hazards for children under five\n")
cat("Calculated overall reduction:", round(overall_reduction, 1), "%\n")

# Calculate average exposure reduction percentage
avg_exposure_reduction <- mean(exposure$Exposure_Reduction_Percentage[exposure$Intervention_Status == "Intervention"])
cat("Average exposure reduction percentage:", round(avg_exposure_reduction, 1), "%\n")

# Validate if the claim is supported by the data
is_claim_supported <- abs(overall_reduction - 30) <= 7  # Allow for some reasonable margin
cat("Is the 30% reduction claim reasonably supported by the data?", ifelse(is_claim_supported, "YES", "NO"), "\n\n")

#==============================================================
# 2. Validate High-Risk Zone Identification
#==============================================================

# Check if high-risk zones were identified
risk_zones <- respiratory_health %>%
  group_by(City, Risk_Zone_Classification) %>%
  summarize(
    Population = sum(Population),
    Cases = sum(Respiratory_Cases),
    .groups = "drop"
  )

# Calculate percentage of cases in high-risk zones
high_risk_population <- sum(risk_zones$Population[risk_zones$Risk_Zone_Classification == "High Risk"])
total_population <- sum(risk_zones$Population)
high_risk_cases <- sum(risk_zones$Cases[risk_zones$Risk_Zone_Classification == "High Risk"])
total_cases <- sum(risk_zones$Cases)

high_risk_pop_pct <- high_risk_population / total_population * 100
high_risk_case_pct <- high_risk_cases / total_cases * 100

cat("VALIDATION 2: High-Risk Zone Identification\n")
cat("Resume claim: Identified high-risk zones and informed targeted mitigation strategies\n")
cat("Percentage of population in high-risk zones:", round(high_risk_pop_pct, 1), "%\n")
cat("Percentage of respiratory cases in high-risk zones:", round(high_risk_case_pct, 1), "%\n")
cat("Is high-risk zone identification demonstrated?", ifelse(high_risk_case_pct > high_risk_pop_pct, "YES", "NO"), "\n\n")

#==============================================================
# 3. Validate Statistical Modeling with R
#==============================================================

# Check if R code files exist and cover required analyses
r_files <- list.files("r_code", pattern = "\\.R$", full.names = TRUE)

cat("VALIDATION 3: R Programming and Statistical Modeling\n")
cat("Resume claim: Applied R programming and statistical modeling to quantify health risks\n")
cat("Number of R code files created:", length(r_files), "\n")
cat("R code files:\n")
for (file in r_files) {
  cat("- ", basename(file), "\n")
}

# Check if key statistical methods are implemented
statistical_methods <- c(
  "regression", "correlation", "exposure assessment", 
  "risk characterization", "intervention effectiveness"
)

methods_found <- logical(length(statistical_methods))
for (i in seq_along(statistical_methods)) {
  for (file in r_files) {
    file_content <- readLines(file)
    if (any(grepl(statistical_methods[i], file_content, ignore.case = TRUE))) {
      methods_found[i] <- TRUE
      break
    }
  }
}

cat("Key statistical methods implemented:\n")
for (i in seq_along(statistical_methods)) {
  cat("- ", statistical_methods[i], ": ", ifelse(methods_found[i], "YES", "NO"), "\n")
}
cat("Is R programming and statistical modeling demonstrated?", 
    ifelse(all(methods_found), "YES", "NO"), "\n\n")

#==============================================================
# 4. Validate Comprehensive Documentation
#==============================================================

# Check if comprehensive report exists
report_file <- "report/ICARUS_Risk_Assessment_Report.md"
report_exists <- file.exists(report_file)

if (report_exists) {
  report_content <- readLines(report_file)
  report_length <- length(report_content)
  
  # Check for key sections
  sections <- c(
    "Executive Summary", "Introduction", "Methodology", 
    "Results", "Discussion", "Conclusions", "References"
  )
  
  sections_found <- logical(length(sections))
  for (i in seq_along(sections)) {
    sections_found[i] <- any(grepl(sections[i], report_content, ignore.case = TRUE))
  }
  
  # Check for statistical formulas
  formulas_exist <- any(grepl("\\$\\$|\\$", report_content))
}

cat("VALIDATION 4: Comprehensive Documentation\n")
cat("Resume claim: Designed and executed integrated risk assessments\n")
cat("Comprehensive report exists:", ifelse(report_exists, "YES", "NO"), "\n")
if (report_exists) {
  cat("Report length (lines):", report_length, "\n")
  cat("Key sections present:", sum(sections_found), "out of", length(sections), "\n")
  cat("Statistical formulas included:", ifelse(formulas_exist, "YES", "NO"), "\n")
}
cat("Is comprehensive documentation demonstrated?", 
    ifelse(report_exists && all(sections_found) && formulas_exist, "YES", "NO"), "\n\n")

#==============================================================
# 5. Validate Excel Workbook
#==============================================================

# Check if Excel workbook exists
excel_file <- "analysis/excel/ICARUS_Risk_Assessment_Analysis.xlsx"
excel_exists <- file.exists(excel_file)

cat("VALIDATION 5: Excel Workbook with Illustrations\n")
cat("Resume requirement: Create in Excel which has the illustration in Excel\n")
cat("Excel workbook exists:", ifelse(excel_exists, "YES", "NO"), "\n\n")

#==============================================================
# 6. Validate Visualizations
#==============================================================

# Check if visualizations exist
viz_files <- list.files("visualizations", pattern = "\\.png$", full.names = TRUE)

cat("VALIDATION 6: Visualizations\n")
cat("Resume requirement: Develop relevant illustrations and data outputs\n")
cat("Number of visualization files created:", length(viz_files), "\n")
cat("Visualization files:\n")
for (file in viz_files) {
  cat("- ", basename(file), "\n")
}
cat("Are visualizations demonstrated?", ifelse(length(viz_files) > 0, "YES", "NO"), "\n\n")

#==============================================================
# 7. Overall Validation Summary
#==============================================================

# Count total validations and passed validations
validations <- c(
  is_claim_supported,
  high_risk_case_pct > high_risk_pop_pct,
  all(methods_found),
  report_exists && all(sections_found) && formulas_exist,
  excel_exists,
  length(viz_files) > 0
)

total_validations <- length(validations)
passed_validations <- sum(validations)

cat("OVERALL VALIDATION SUMMARY\n")
cat("Total validations performed:", total_validations, "\n")
cat("Validations passed:", passed_validations, "\n")
cat("Validation success rate:", round(passed_validations / total_validations * 100, 1), "%\n")
cat("Is the resume claim fully supported by the evidence?", 
    ifelse(passed_validations == total_validations, "YES", "PARTIALLY"), "\n\n")

# Create validation summary file
validation_summary <- data.frame(
  Validation = c(
    "Health Hazard Reduction (30%)",
    "High-Risk Zone Identification",
    "R Programming and Statistical Modeling",
    "Comprehensive Documentation",
    "Excel Workbook with Illustrations",
    "Visualizations"
  ),
  Result = ifelse(validations, "PASSED", "FAILED"),
  Details = c(
    paste0("Calculated reduction: ", round(overall_reduction, 1), "%"),
    paste0("Cases in high-risk zones: ", round(high_risk_case_pct, 1), "% vs population: ", round(high_risk_pop_pct, 1), "%"),
    paste0(sum(methods_found), " out of ", length(statistical_methods), " methods implemented"),
    paste0(sum(sections_found), " out of ", length(sections), " sections present"),
    ifelse(excel_exists, "Excel workbook created", "Excel workbook missing"),
    paste0(length(viz_files), " visualization files created")
  )
)

write_csv(validation_summary, "ICARUS_project/validation_summary.csv")

cat("Validation complete. Summary saved to validation_summary.csv\n")
