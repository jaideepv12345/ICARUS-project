###############################################################
# ICARUS Project - Risk Assessment Data Preparation
# This script loads and prepares the data for analysis
###############################################################

# Load required libraries
library(tidyverse)
library(readr)
library(dplyr)
library(lubridate)

# Set working directory (modify as needed)
# setwd("/path/to/ICARUS_project")

# Create data directory structure if it doesn't exist
dir.create("data", showWarnings = FALSE)

#==============================================================
# 1. Load Raw Data
#==============================================================

# Function to read data with error handling
safe_read_csv <- function(file_path) {
  tryCatch({
    read_csv(file_path)
  }, error = function(e) {
    message(paste("Error reading file:", file_path))
    message(e)
    return(NULL)
  })
}

# Load air pollution data
air_pollution <- safe_read_csv("data/air_pollution_data.csv")

# Load respiratory health data
respiratory_health <- safe_read_csv("data/respiratory_health_data.csv")

# Load demographic data
demographic <- safe_read_csv("data/demographic_data.csv")

# Load exposure assessment data
exposure <- safe_read_csv("data/exposure_assessment_data.csv")

# Print data summaries
cat("Air pollution data dimensions:", dim(air_pollution)[1], "rows,", dim(air_pollution)[2], "columns\n")
cat("Respiratory health data dimensions:", dim(respiratory_health)[1], "rows,", dim(respiratory_health)[2], "columns\n")
cat("Demographic data dimensions:", dim(demographic)[1], "rows,", dim(demographic)[2], "columns\n")
cat("Exposure data dimensions:", dim(exposure)[1], "rows,", dim(exposure)[2], "columns\n")

#==============================================================
# 2. Data Cleaning and Preprocessing
#==============================================================

# Check for missing values
missing_values <- data.frame(
  air_pollution = sum(is.na(air_pollution)),
  respiratory_health = sum(is.na(respiratory_health)),
  demographic = sum(is.na(demographic)),
  exposure = sum(is.na(exposure))
)

print("Missing values by dataset:")
print(missing_values)

# Clean air pollution data
air_pollution_clean <- air_pollution %>%
  # Convert to appropriate types
  mutate(
    Year = as.integer(Year),
    PM2.5 = as.numeric(PM2.5),
    PM10 = as.numeric(PM10),
    NO2 = as.numeric(NO2),
    O3 = as.numeric(O3),
    SO2 = as.numeric(SO2)
  ) %>%
  # Add season as factor
  mutate(Season = factor(Season, levels = c("Winter", "Summer")))

# Clean respiratory health data
respiratory_health_clean <- respiratory_health %>%
  # Convert to appropriate types
  mutate(
    Year = as.integer(Year),
    Population = as.integer(Population),
    Respiratory_Cases = as.integer(Respiratory_Cases),
    Asthma_Cases = as.integer(Asthma_Cases),
    Pneumonia_Cases = as.integer(Pneumonia_Cases),
    Bronchitis_Cases = as.integer(Bronchitis_Cases)
  ) %>%
  # Add season as factor
  mutate(Season = factor(Season, levels = c("Winter", "Summer"))) %>%
  # Add risk zone as factor
  mutate(Risk_Zone_Classification = factor(Risk_Zone_Classification, 
                                          levels = c("Low Risk", "Medium Risk", "High Risk")))

# Clean demographic data
demographic_clean <- demographic %>%
  # Convert to appropriate types
  mutate(
    Year = as.integer(Year),
    Total_Population = as.integer(Total_Population),
    Population_Under_5 = as.integer(Population_Under_5),
    Population_Density = as.numeric(Population_Density),
    Green_Space_Percentage = as.numeric(Green_Space_Percentage)
  )

# Clean exposure data
exposure_clean <- exposure %>%
  # Convert to appropriate types
  mutate(
    Year = as.integer(Year),
    Exposure_Duration_Hours = as.numeric(Exposure_Duration_Hours),
    Indoor_Outdoor_Ratio = as.numeric(Indoor_Outdoor_Ratio),
    Population_Exposed = as.integer(Population_Exposed),
    Children_Under_5_Exposed = as.integer(Children_Under_5_Exposed),
    Respiratory_Risk_Index = as.numeric(Respiratory_Risk_Index),
    Exposure_Reduction_Percentage = as.numeric(Exposure_Reduction_Percentage)
  ) %>%
  # Add season as factor
  mutate(Season = factor(Season, levels = c("Winter", "Summer"))) %>%
  # Add intervention status as factor
  mutate(Intervention_Status = factor(Intervention_Status, 
                                     levels = c("Pre-Intervention", "Intervention")))

#==============================================================
# 3. Create Derived Variables
#==============================================================

# Calculate case rates per 1000 children
respiratory_health_clean <- respiratory_health_clean %>%
  mutate(
    Respiratory_Rate = (Respiratory_Cases / Population) * 1000,
    Asthma_Rate = (Asthma_Cases / Population) * 1000,
    Pneumonia_Rate = (Pneumonia_Cases / Population) * 1000,
    Bronchitis_Rate = (Bronchitis_Cases / Population) * 1000
  )

# Calculate exposure metrics
exposure_clean <- exposure_clean %>%
  mutate(
    Total_Exposure = Exposure_Duration_Hours * Indoor_Outdoor_Ratio,
    Exposure_Per_Child = (Total_Exposure * Population_Exposed) / Children_Under_5_Exposed
  )

# Calculate pollution reduction by city and site type
pollution_reduction <- air_pollution_clean %>%
  group_by(City, Site_Type, Season) %>%
  summarize(
    Avg_PM25 = mean(PM2.5),
    Avg_NO2 = mean(NO2),
    .groups = "drop"
  ) %>%
  pivot_wider(
    names_from = Season,
    values_from = c(Avg_PM25, Avg_NO2)
  ) %>%
  mutate(
    PM25_Reduction = (Avg_PM25_Winter - Avg_PM25_Summer) / Avg_PM25_Winter * 100,
    NO2_Reduction = (Avg_NO2_Winter - Avg_NO2_Summer) / Avg_NO2_Winter * 100
  )

print("Pollution reduction by city and site type:")
print(pollution_reduction)

#==============================================================
# 4. Save Processed Data
#==============================================================

# Save cleaned datasets
write_csv(air_pollution_clean, "data/air_pollution_clean.csv")
write_csv(respiratory_health_clean, "data/respiratory_health_clean.csv")
write_csv(demographic_clean, "data/demographic_clean.csv")
write_csv(exposure_clean, "data/exposure_clean.csv")
write_csv(pollution_reduction, "data/pollution_reduction.csv")

cat("Data preparation complete. Cleaned datasets saved to data directory.\n")
