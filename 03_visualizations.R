###############################################################
# ICARUS Project - Visualization Code
# This script creates visualizations for the risk assessment
###############################################################

# Load required libraries
library(tidyverse)
library(readr)
library(dplyr)
library(ggplot2)
library(viridis)
library(gridExtra)
library(scales)
library(sf)
library(corrplot)

# Set working directory (modify as needed)
# setwd("/path/to/ICARUS_project")

# Create visualizations directory if it doesn't exist
dir.create("visualizations", showWarnings = FALSE)

# Load cleaned data
air_pollution <- read_csv("data/air_pollution_clean.csv")
respiratory_health <- read_csv("data/respiratory_health_clean.csv")
demographic <- read_csv("data/demographic_clean.csv")
exposure <- read_csv("data/exposure_clean.csv")
risk_summary <- read_csv("data/risk_summary.csv")
intervention_analysis <- read_csv("data/intervention_analysis.csv")

# Set theme for all plots
theme_set(theme_minimal() + 
          theme(text = element_text(size = 12),
                plot.title = element_text(size = 16, face = "bold"),
                plot.subtitle = element_text(size = 14),
                axis.title = element_text(size = 14),
                legend.title = element_text(size = 12),
                legend.text = element_text(size = 10)))

#==============================================================
# 1. PM2.5 Levels by City and Site Type
#==============================================================

pm25_plot <- ggplot(air_pollution, aes(x = City, y = PM2.5, fill = Site_Type)) +
  geom_bar(stat = "identity", position = position_dodge()) +
  scale_fill_viridis_d() +
  labs(
    title = "PM2.5 Levels by City and Site Type (2017)",
    x = "City",
    y = "PM2.5 Concentration (μg/m³)",
    fill = "Site Type"
  ) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))

# Save the plot
ggsave("visualizations/pm25_by_city_site.png", pm25_plot, width = 12, height = 8, dpi = 300)

#==============================================================
# 2. Respiratory Cases by City and Age Group
#==============================================================

resp_by_age <- respiratory_health %>%
  group_by(City, Age_Group) %>%
  summarize(Respiratory_Cases = sum(Respiratory_Cases), .groups = "drop")

resp_plot <- ggplot(resp_by_age, aes(x = City, y = Respiratory_Cases, fill = Age_Group)) +
  geom_bar(stat = "identity", position = position_dodge()) +
  scale_fill_viridis_d() +
  labs(
    title = "Respiratory Cases by City and Age Group (2017)",
    x = "City",
    y = "Number of Respiratory Cases",
    fill = "Age Group"
  ) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))

# Save the plot
ggsave("visualizations/respiratory_cases_by_city_age.png", resp_plot, width = 12, height = 8, dpi = 300)

#==============================================================
# 3. Risk Zone Map (Bubble Chart)
#==============================================================

risk_zones <- respiratory_health %>%
  group_by(City, Risk_Zone_Classification) %>%
  summarize(Population = sum(Population), .groups = "drop")

# Create a risk score for ordering
risk_zones$Risk_Score <- as.numeric(factor(risk_zones$Risk_Zone_Classification, 
                                          levels = c("Low Risk", "Medium Risk", "High Risk")))

risk_map <- ggplot(risk_zones, aes(x = Risk_Score, y = City, size = Population, color = Risk_Zone_Classification)) +
  geom_point(alpha = 0.7) +
  scale_color_viridis_d() +
  scale_size_continuous(range = c(5, 20)) +
  labs(
    title = "Risk Zone Distribution by City (2017)",
    x = "Risk Index",
    y = "City",
    size = "Population",
    color = "Risk Classification"
  ) +
  theme(legend.position = "right")

# Save the plot
ggsave("visualizations/risk_zone_map.png", risk_map, width = 12, height = 8, dpi = 300)

#==============================================================
# 4. Pre vs Post Intervention Respiratory Risk
#==============================================================

# Prepare data for pre-post comparison
pre_post <- exposure %>%
  group_by(City, Intervention_Status) %>%
  summarize(Respiratory_Risk_Index = mean(Respiratory_Risk_Index), .groups = "drop") %>%
  pivot_wider(
    names_from = Intervention_Status,
    values_from = Respiratory_Risk_Index
  ) %>%
  mutate(Reduction_Percentage = (`Pre-Intervention` - Intervention) / `Pre-Intervention` * 100)

# Create bar plot
pre_post_plot <- ggplot(pre_post, aes(x = City)) +
  geom_bar(aes(y = `Pre-Intervention`, fill = "Pre-Intervention"), stat = "identity", position = position_dodge(), width = 0.4) +
  geom_bar(aes(y = Intervention, fill = "Post-Intervention"), stat = "identity", position = position_dodge(width = 0.4), width = 0.4) +
  geom_text(aes(y = `Pre-Intervention` + 0.2, label = sprintf("%.1f%%", Reduction_Percentage)),
            position = position_dodge(width = 0.4), vjust = 0) +
  scale_fill_manual(values = c("Pre-Intervention" = "#3498db", "Post-Intervention" = "#2ecc71")) +
  labs(
    title = "Respiratory Risk Index: Pre vs Post Intervention (2017)",
    x = "City",
    y = "Respiratory Risk Index",
    fill = ""
  ) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))

# Save the plot
ggsave("visualizations/pre_post_intervention.png", pre_post_plot, width = 12, height = 8, dpi = 300)

#==============================================================
# 5. Correlation Heatmap
#==============================================================

# Prepare data for correlation analysis
merged_data <- air_pollution %>%
  select(City, Site_Type, PM2.5, NO2) %>%
  left_join(
    respiratory_health %>%
      group_by(City) %>%
      summarize(
        Respiratory_Cases = mean(Respiratory_Cases),
        Hospitalization_Rate = mean(Hospitalization_Rate),
        .groups = "drop"
      ),
    by = "City"
  )

# Calculate correlation matrix
corr_matrix <- merged_data %>%
  select(PM2.5, NO2, Respiratory_Cases, Hospitalization_Rate) %>%
  cor(use = "pairwise.complete.obs")

# Create heatmap
corr_plot <- corrplot(corr_matrix, method = "color", type = "upper", 
                     addCoef.col = "black", tl.col = "black", tl.srt = 45,
                     col = colorRampPalette(c("#3498db", "#f1c40f", "#e74c3c"))(100))

# Save the plot (using png directly since corrplot doesn't work well with ggsave)
png("visualizations/correlation_heatmap.png", width = 10, height = 8, units = "in", res = 300)
corrplot(corr_matrix, method = "color", type = "upper", 
         addCoef.col = "black", tl.col = "black", tl.srt = 45,
         col = colorRampPalette(c("#3498db", "#f1c40f", "#e74c3c"))(100))
dev.off()

#==============================================================
# 6. Exposure Reduction by Zone
#==============================================================

exposure_reduction <- exposure %>%
  filter(Intervention_Status == "Intervention") %>%
  group_by(City) %>%
  summarize(Exposure_Reduction_Percentage = mean(Exposure_Reduction_Percentage), .groups = "drop") %>%
  arrange(desc(Exposure_Reduction_Percentage))

reduction_plot <- ggplot(exposure_reduction, aes(x = reorder(City, -Exposure_Reduction_Percentage), 
                                               y = Exposure_Reduction_Percentage, fill = City)) +
  geom_bar(stat = "identity") +
  geom_hline(yintercept = 30, linetype = "dashed", color = "red", size = 1) +
  scale_fill_viridis_d() +
  labs(
    title = "Average Exposure Reduction by City After Intervention (2017)",
    x = "City",
    y = "Exposure Reduction (%)"
  ) +
  theme(legend.position = "none",
        axis.text.x = element_text(angle = 45, hjust = 1))

# Save the plot
ggsave("visualizations/exposure_reduction_by_city.png", reduction_plot, width = 12, height = 8, dpi = 300)

#==============================================================
# 7. Health Hazard Reduction Summary
#==============================================================

# Calculate overall reduction
pre_intervention <- mean(exposure$Respiratory_Risk_Index[exposure$Intervention_Status == "Pre-Intervention"])
post_intervention <- mean(exposure$Respiratory_Risk_Index[exposure$Intervention_Status == "Intervention"])
reduction_pct <- (pre_intervention - post_intervention) / pre_intervention * 100

# Create summary data
summary_data <- data.frame(
  Category = c("Overall Health Hazard\nReduction", "Target Reduction"),
  Value = c(reduction_pct, 30),
  Color = c("#3498db", "#e74c3c")
)

# Create summary plot
summary_plot <- ggplot(summary_data, aes(x = Category, y = Value, fill = Color)) +
  geom_bar(stat = "identity", width = 0.5) +
  geom_text(aes(label = sprintf("%.1f%%", Value)), vjust = -0.5, size = 5, fontface = "bold") +
  scale_fill_identity() +
  labs(
    title = "Health Hazard Reduction Achievement vs Target (2017)",
    y = "Reduction Percentage (%)",
    x = ""
  ) +
  theme(axis.text.x = element_text(size = 12))

# Save the plot
ggsave("visualizations/health_hazard_reduction_summary.png", summary_plot, width = 10, height = 6, dpi = 300)

#==============================================================
# 8. Additional Visualization: Age-Specific Risk by City
#==============================================================

age_risk_plot <- ggplot(risk_summary, aes(x = Age_Group, y = Avg_RRI, fill = Season)) +
  geom_bar(stat = "identity", position = position_dodge()) +
  facet_wrap(~ City) +
  scale_fill_manual(values = c("Winter" = "#3498db", "Summer" = "#f39c12")) +
  labs(
    title = "Age-Specific Respiratory Risk by City and Season",
    x = "Age Group",
    y = "Average Respiratory Risk Index",
    fill = "Season"
  ) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))

# Save the plot
ggsave("visualizations/age_specific_risk.png", age_risk_plot, width = 12, height = 8, dpi = 300)

#==============================================================
# 9. Additional Visualization: PM2.5 Source Contributions
#==============================================================

# Prepare source contribution data
source_data <- air_pollution %>%
  select(City, Site_Type, 
         Traffic_Exhaust_Contribution, Traffic_NonExhaust_Contribution,
         Biomass_Burning_Contribution, Fuel_Oil_Contribution,
         Soil_Dust_Contribution, Sea_Salt_Contribution,
         Secondary_Aerosol_Contribution) %>%
  group_by(City, Site_Type) %>%
  summarize(across(ends_with("Contribution"), mean), .groups = "drop") %>%
  pivot_longer(
    cols = ends_with("Contribution"),
    names_to = "Source",
    values_to = "Percentage"
  ) %>%
  mutate(Source = str_replace(Source, "_Contribution", ""))

# Create stacked bar plot
source_plot <- ggplot(source_data, aes(x = interaction(City, Site_Type), y = Percentage, fill = Source)) +
  geom_bar(stat = "identity") +
  scale_fill_viridis_d() +
  labs(
    title = "PM2.5 Source Contributions by City and Site Type",
    x = "",
    y = "Contribution Percentage (%)",
    fill = "Source"
  ) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))

# Save the plot
ggsave("visualizations/pm25_source_contributions.png", source_plot, width = 14, height = 8, dpi = 300)

cat("All visualizations have been created and saved to the visualizations directory.\n")
