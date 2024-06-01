/* =========================================================================
 * EV Battery Management System (BMS) — Parameter Configuration Header
 * File: generated_code/BMS_Controller_params.h
 * Engineering Standard: MISRA-C:2012 / ISO 26262 / ASPICE Level 1-2
 * Author: Phan Le Nhat Anh
 * ========================================================================= */

#ifndef BMS_CONTROLLER_PARMS_H
#define BMS_CONTROLLER_PARMS_H

#ifdef __cplusplus
extern "C" {
#endif

/* Simulation & Sample Time Parameters */
#define BMS_SAMPLE_TIME_SEC         (0.001f)   /* 1 ms Control Step Time */
#define BMS_NUM_CELLS               (4U)       /* 4 Series Cells (4S Configuration) */

/* Battery Pack Capacity & Physical Parameters */
#define BMS_NOMINAL_CAPACITY_AH     (50.0f)    /* 50 Ah Nominal Capacity */
#define BMS_NOMINAL_CAPACITY_AS     (180000.0f)/* 50 Ah * 3600 s = 180,000 As */
#define BMS_CELL_MIN_VOLT           (2.80f)    /* Under-Voltage Fault Threshold [V] */
#define BMS_CELL_MAX_VOLT           (4.25f)    /* Over-Voltage Fault Threshold [V] */
#define BMS_PACK_MAX_CURRENT        (150.0f)   /* Over-Current Fault Threshold [A] */
#define BMS_PACK_MAX_TEMP           (60.0f)    /* Over-Temperature Fault Threshold [degC] */

/* Passive Cell Balancing Parameters */
#define BMS_BAL_DELTA_VOLT_TH       (0.010f)   /* 10 mV Cell Imbalance Activation Threshold */
#define BMS_BAL_MIN_CELL_VOLT       (4.00f)    /* Minimum Cell Voltage to Allow Balancing [V] */
#define BMS_BAL_MAX_CURRENT         (5.0f)     /* Maximum Current to Allow Balancing [A] */

/* Thermal Management PID Controller Parameters */
#define BMS_THERMAL_TARGET_TEMP     (30.0f)    /* Target Pack Operating Temp [degC] */
#define BMS_THERMAL_COOLING_START   (35.0f)    /* Active Cooling Activation Temp [degC] */
#define BMS_PID_KP                  (10.0f)    /* Thermal PID Proportional Gain */
#define BMS_PID_KI                  (0.50f)    /* Thermal PID Integral Gain */
#define BMS_PID_KD                  (0.10f)    /* Thermal PID Derivative Gain */

/* OCV-SoC Lookup Table Data Points (13 Points) */
#define BMS_OCV_LUT_SIZE            (13U)

#ifdef __cplusplus
}
#endif

#endif /* BMS_CONTROLLER_PARMS_H */
