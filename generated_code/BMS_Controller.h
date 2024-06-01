/* =========================================================================
 * EV Battery Management System (BMS) — Production C Public API Header
 * File: generated_code/BMS_Controller.h
 * Engineering Standard: MISRA-C:2012 / ISO 26262 / ASPICE Level 1-2
 * Author: Phan Le Nhat Anh
 * ========================================================================= */

#ifndef BMS_CONTROLLER_H
#define BMS_CONTROLLER_H

#include "BMS_Controller_params.h"

#ifdef __cplusplus
extern "C" {
#endif

/* Stateflow FSM Safety States Enum */
typedef enum {
    BMS_STATE_STANDBY       = 1,
    BMS_STATE_CHARGING      = 2,
    BMS_STATE_DISCHARGING   = 3,
    BMS_STATE_THERMAL_MGMT  = 4,
    BMS_STATE_FAULT_CUTOFF  = 5
} BMS_FSM_State_t;

/* BMS Controller Input Struct (From Sensor Processing) */
typedef struct {
    float V_cells_meas[BMS_NUM_CELLS]; /* [4x1] Measured Cell Voltages [V] */
    float I_pack_meas;                 /* Measured Pack Current [A] (+ = discharge, - = charge) */
    float T_pack_meas;                 /* Measured Pack Temperature [degC] */
} BMS_Inputs_t;

/* BMS Controller Output Struct (To Actuators & Relays) */
typedef struct {
    float HV_Relay_State;              /* 1.0 = CLOSED (Normal), 0.0 = OPEN (Fault Cutoff) */
    float Bal_switches[BMS_NUM_CELLS]; /* [4x1] Passive Cell Balance Switches (1.0 = ON, 0.0 = OFF) */
    float Cooling_duty;                /* Liquid Cooling Pump Duty Cycle [%] (0.0 to 100.0) */
    float SoC_est;                     /* Estimated State of Charge [%] (0.0 to 100.0) */
    float State_id;                    /* FSM State ID (1.0 to 5.0) */
} BMS_Outputs_t;

/* BMS Internal Persistent State Struct (Zero Dynamic Memory Allocation) */
typedef struct {
    float soc_integral_As;             /* Accumulated Charge [As] */
    float pid_integral;                /* Thermal PID Integral State */
    float prev_error;                  /* Thermal PID Derivative State */
    BMS_FSM_State_t fsm_state;         /* Current Safety FSM State */
    float ocv_timer_sec;               /* Rest Timer for OCV Calibration [s] */
} BMS_State_t;

/* Public API Functions */

/**
 * @brief Initialize BMS Controller State Structure
 * @param state Pointer to internal state struct
 * @param initial_soc_pct Initial SoC percentage (e.g. 80.0f)
 */
void BMS_Controller_initialize(BMS_State_t *state, float initial_soc_pct);

/**
 * @brief Execute 1 ms BMS Control Loop Step
 * @param inputs Pointer to sensor inputs struct
 * @param outputs Pointer to output commands struct
 * @param state Pointer to persistent state struct
 */
void BMS_Controller_step(const BMS_Inputs_t *inputs, BMS_Outputs_t *outputs, BMS_State_t *state);

#ifdef __cplusplus
}
#endif

#endif /* BMS_CONTROLLER_H */
