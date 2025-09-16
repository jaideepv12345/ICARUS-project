###############################################################
# ICARUS Project - Statistical Analysis
# This script performs the core statistical analyses for the risk assessment
###############################################################

# Load required libraries
library(tidyverse)
library(readr)
library(dplyr)
library(stats)
library(lmtest)
library(car)
library(sandwich)

# Set working directory (modify as needed)
# setwd("/path/to/ICARUS_project")

# Load cleaned data
air_pollution <- read_csv("data/air_pollution_clean.csv")
respiratory_health <- read_csv("data/respiratory_health_clean.csv")
demographic <- read_csv("data/demographic_clean.csv")
exposure <- read_csv("data/exposure_clean.csv")

#==============================================================
# 1. Exposure Assessment
#==============================================================

# Calculate exposure using the formula: E_i = C_i × T_i × IR_i × F_i
# Where:
# - E_i = Exposure for population group i
# - C_i = Concentration of pollutant in environment for group i (μg/m³)
# - T_i = Time spent in the environment (hours/day)
# - IR_i = Inhalation rate for group i (m³/hour)
# - F_i = Factor adjusting for indoor-outdoor ratio

# Define age-specific inhalation rates using the formula: IR_age = 0.2 + 0.025 × age
inhalation_rates <- data.frame(
  Age_Group = c("0-1", "1-2", "2-3", "3-4", "4-5"),
  Age_Midpoint = c(0.5, 1.5, 2.5, 3.5, 4.5),
  IR = c(0.2 + 0.025 * 0.5, 0.2 + 0.025 * 1.5, 0.2 + 0.025 * 2.5, 
         0.2 + 0.025 * 3.5, 0.2 + 0.025 * 4.5)
)

print("Age-specific inhalation rates (m³/hour):")
print(inhalation_rates)

# Join respiratory health data with air pollution data
exposure_analysis <- respiratory_health %>%
  left_join(air_pollution %>% 
              select(City, Site_Type, Season, PM2.5, NO2),
            by = c("City", "Season")) %>%
  # Add inhalation rates
  left_join(inhalation_rates, by = "Age_Group") %>%
  # Assume 12 hours of exposure per day for simplicity
  mutate(
    Exposure_Hours = 12,
    # Indoor/outdoor ratio from literature (typically 0.6-0.8)
    Indoor_Outdoor_Ratio = 0.7,
    # Calculate PM2.5 exposure
    PM25_Exposure = PM2.5 * Exposure_Hours * IR * Indoor_Outdoor_Ratio,
    # Calculate NO2 exposure
    NO2_Exposure = NO2 * Exposure_Hours * IR * Indoor_Outdoor_Ratio
  )

# Summarize exposure by city and age group
exposure_summary <- exposure_analysis %>%
  group_by(City, Age_Group) %>%
  summarize(
    Avg_PM25_Exposure = mean(PM25_Exposure, na.rm = TRUE),
    Avg_NO2_Exposure = mean(NO2_Exposure, na.rm = TRUE),
    Avg_Respiratory_Rate = mean(Respiratory_Cases / Population * 1000, na.rm = TRUE),
    .groups = "drop"
  )

print("Average exposure and respiratory rates by city and age group:")
print(head(exposure_summary))

#==============================================================
# 2. Risk Characterization
#==============================================================

# Calculate Respiratory Risk Index (RRI) using a modified hazard quotient approach:
# RRI = ∑(E_j / RfC_j) × SF_j
# Where:
# - E_j = Exposure to pollutant j
# - RfC_j = Reference concentration for pollutant j
# - SF_j = Severity factor for pollutant j

# Define reference concentrations and severity factors
pollutant_factors <- data.frame(
  Pollutant = c("PM2.5", "NO2"),
  RfC = c(12, 40),  # Reference concentrations in μg/m³
  SF = c(3, 2)      # Severity factors (1-3 scale)
)

# Calculate RRI for each observation
risk_analysis <- exposure_analysis %>%
  mutate(
    PM25_HQ = PM25_Exposure / pollutant_factors$RfC[1],
    NO2_HQ = NO2_Exposure / pollutant_factors$RfC[2],
    PM25_Risk = PM25_HQ * pollutant_factors$SF[1],
    NO2_Risk = NO2_HQ * pollutant_factors$SF[2],
    RRI = PM25_Risk + NO2_Risk
  )

# Summarize risk by city, age group, and season
risk_summary <- risk_analysis %>%
  group_by(City, Age_Group, Season) %>%
  summarize(
    Avg_RRI = mean(RRI, na.rm = TRUE),
    Avg_Respiratory_Rate = mean(Respiratory_Cases / Population * 1000, na.rm = TRUE),
    .groups = "drop"
  )

print("Average Respiratory Risk Index by city, age group, and season:")
print(head(risk_summary))

#==============================================================
# 3. Multiple Linear Regression Analysis
#==============================================================

# Prepare data for regression
regression_data <- risk_analysis %>%
  # Create binary season variable
  mutate(
    Winter = ifelse(Season == "Winter", 1, 0),
    # Create numeric age variable (midpoint of age group)
    Age = case_when(
      Age_Group == "0-1" ~ 0.5,
      Age_Group == "1-2" ~ 1.5,
      Age_Group == "2-3" ~ 2.5,
      Age_Group == "3-4" ~ 3.5,
      Age_Group == "4-5" ~ 4.5
    )
  ) %>%
  # Join with demographic data to get SES
  left_join(demographic %>% 
              select(City, Zone_Type, Socioeconomic_Status),
            by = c("City")) %>%
  # Convert SES to numeric
  mutate(
    SES_Numeric = case_when(
      Socioeconomic_Status == "Low" ~ 1,
      Socioeconomic_Status == "Medium-Low" ~ 2,
      Socioeconomic_Status == "Medium" ~ 3,
      Socioeconomic_Status == "Medium-High" ~ 4,
      Socioeconomic_Status == "High" ~ 5
    )
  )

# Run multiple linear regression model
# RC_ij = β₀ + β₁PM2.5_i + β₂NO2_i + β₃Age_j + β₄Season + β₅SES_i + ε_ij
model <- lm(Respiratory_Cases ~ PM2.5 + NO2 + Age + Winter + SES_Numeric, 
            data = regression_data)

# Print model summary
cat("\nMultiple Linear Regression Model Results:\n")
print(summary(model))

# Check for multicollinearity
cat("\nVariance Inflation Factors (checking for multicollinearity):\n")
print(vif(model))

# Calculate robust standard errors
robust_se <- sqrt(diag(vcovHC(model, type = "HC1")))
cat("\nRobust standard errors:\n")
print(robust_se)

# Calculate correlation between PM2.5 and respiratory cases
pm25_cor <- cor.test(regression_data$PM2.5, regression_data$Respiratory_Cases)
cat("\nCorrelation between PM2.5 and respiratory cases:\n")
print(pm25_cor)

# Calculate correlation between NO2 and hospitalization rates
no2_cor <- cor.test(regression_data$NO2, regression_data$Hospitalization_Rate)
cat("\nCorrelation between NO2 and hospitalization rates:\n")
print(no2_cor)

#==============================================================
# 4. Intervention Effectiveness Analysis
#==============================================================

# Calculate pre and post intervention risk indices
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

cat("\nIntervention effectiveness by city:\n")
print(intervention_analysis)

# Calculate overall reduction
overall_pre <- mean(exposure$Respiratory_Risk_Index[exposure$Intervention_Status == "Pre-Intervention"])
overall_post <- mean(exposure$Respiratory_Risk_Index[exposure$Intervention_Status == "Intervention"])
overall_reduction <- (overall_pre - overall_post) / overall_pre * 100

cat("\nOverall health hazard reduction:\n")
cat("Pre-intervention average RRI:", overall_pre, "\n")
cat("Post-intervention average RRI:", overall_post, "\n")
cat("Percentage reduction:", overall_reduction, "%\n")

# Difference-in-differences analysis
# Y_it = β₀ + β₁Treat_i + β₂Post_t + β₃(Treat_i × Post_t) + ε_it

# For this analysis, we would need control zones that didn't receive interventions
# Since all zones received interventions in our dataset, we'll simulate a DiD analysis
# by comparing high-risk zones (treatment) to low-risk zones (control)

did_data <- exposure %>%
  # Create binary variables for DiD
  mutate(
    Treatment = ifelse(PM25_Exposure_Level == "High", 1, 0),
    Post = ifelse(Intervention_Status == "Intervention", 1, 0),
    Treat_Post = Treatment * Post
  )

# Run DiD model
did_model <- lm(Respiratory_Risk_Index ~ Treatment + Post + Treat_Post, data = did_data)

cat("\nDifference-in-Differences Analysis Results:\n")
print(summary(did_model))

# The coefficient of Treat_Post represents the intervention effect

#==============================================================
# 5. Save Results
#==============================================================

# Save key analysis results
write_csv(exposure_summary, "data/exposure_summary.csv")
write_csv(risk_summary, "data/risk_summary.csv")
write_csv(intervention_analysis, "data/intervention_analysis.csv")

# Save model results
model_results <- data.frame(
  Variable = names(coef(model)),
  Coefficient = coef(model),
  Std_Error = robust_se,
  P_Value = summary(model)$coefficients[,4]
)

write_csv(model_results, "data/regression_results.csv")

# Save overall findings
overall_findings <- data.frame(
  Metric = c("PM2.5-Respiratory Correlation", "NO2-Hospitalization Correlation", 
             "Pre-Intervention RRI", "Post-Intervention RRI", "Overall Reduction (%)"),
  Value = c(pm25_cor$estimate, no2_cor$estimate, 
            overall_pre, overall_post, overall_reduction)
)

write_csv(overall_findings, "data/overall_findings.csv")

cat("Statistical analysis complete. Results saved to data directory.\n")
