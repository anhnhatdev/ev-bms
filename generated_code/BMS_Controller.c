/* =========================================================================
 * EV Battery Management System (BMS) — Production C Implementation Source
 * File: generated_code/BMS_Controller.c
 * Engineering Standard: MISRA-C:2012 / ISO 26262 / ASPICE Level 1-2
 * Author: Phan Le Nhat Anh
 * Model Traceability: Derived 1:1 from Simulink model bms_controller.slx
 * ========================================================================= */

#include "BMS_Controller.h"
#include <math.h>

/* Helper clamp function for safety saturation */
static float clamp_float(float val, float min_val, float max_val) {
    if (val < min_val) {
        return min_val;
    } else if (val > max_val) {
        return max_val;
    } else {
        return val;
    }
}

/* Linear OCV-SoC Lookup Table Interpolation */
static float bms_lookup_ocv_soc(float ocv_volt) {
    static const float ocv_points[BMS_OCV_LUT_SIZE] = {
        3.00f, 3.25f, 3.45f, 3.60f, 3.65f, 3.70f, 3.75f, 3.82f, 3.90f, 4.02f, 4.15f, 4.20f, 4.25f
    };
    static const float soc_points[BMS_OCV_LUT_SIZE] = {
        0.00f, 0.05f, 0.10f, 0.20f, 0.30f, 0.40f, 0.50f, 0.60f, 0.70f, 0.80f, 0.90f, 0.95f, 1.00f
    };

    if (ocv_volt <= ocv_points[0]) {
        return soc_points[0];
    }
    if (ocv_volt >= ocv_points[BMS_OCV_LUT_SIZE - 1U]) {
        return soc_points[BMS_OCV_LUT_SIZE - 1U];
    }

    unsigned int i;
    for (i = 0U; i < (BMS_OCV_LUT_SIZE - 1U); i++) {
        if (ocv_volt >= ocv_points[i] && ocv_volt <= ocv_points[i + 1U]) {
            float frac = (ocv_volt - ocv_points[i]) / (ocv_points[i + 1U] - ocv_points[i]);
            return soc_points[i] + frac * (soc_points[i + 1U] - soc_points[i]);
        }
    }
    return 0.80f;
}

/* API: Initialize BMS Controller State Structure */
void BMS_Controller_initialize(BMS_State_t *state, float initial_soc_pct) {
    if (state != (void *)0) {
        float soc_bounded = clamp_float(initial_soc_pct, 0.0f, 100.0f);
        state->soc_integral_As = (soc_bounded / 100.0f) * BMS_NOMINAL_CAPACITY_AS;
        state->pid_integral    = 0.0f;
        state->prev_error      = 0.0f;
        state->fsm_state       = BMS_STATE_STANDBY;
        state->ocv_timer_sec   = 0.0f;
    }
}

/* API: Execute 1 ms Control Loop Step */
void BMS_Controller_step(const BMS_Inputs_t *inputs, BMS_Outputs_t *outputs, BMS_State_t *state) {
    if ((inputs == (void *)0) || (outputs == (void *)0) || (state == (void *)0)) {
        return;
    }

    /* ---------------------------------------------------------------------
     * 1. SoC Estimator (Coulomb Counting + OCV Rest Calibration)
     * Traceability: bms_controller.slx -> BMS_Master_Controller -> Section 1
     * --------------------------------------------------------------------- */
    if (fabsf(inputs->I_pack_meas) < 0.1f) {
        state->ocv_timer_sec += BMS_SAMPLE_TIME_SEC;
        if (state->ocv_timer_sec > 600.0f) { /* Rest > 10 mins */
            float v_sum = 0.0f;
            unsigned int i;
            for (i = 0U; i < BMS_NUM_CELLS; i++) {
                v_sum += inputs->V_cells_meas[i];
            }
            float v_avg = v_sum / (float)BMS_NUM_CELLS;
            float soc_ocv_frac = bms_lookup_ocv_soc(v_avg);
            state->soc_integral_As = soc_ocv_frac * BMS_NOMINAL_CAPACITY_AS;
        }
    } else {
        state->ocv_timer_sec = 0.0f;
        state->soc_integral_As -= (inputs->I_pack_meas * BMS_SAMPLE_TIME_SEC);
    }

    state->soc_integral_As = clamp_float(state->soc_integral_As, 0.0f, BMS_NOMINAL_CAPACITY_AS);
    float soc_frac = state->soc_integral_As / BMS_NOMINAL_CAPACITY_AS;
    outputs->SoC_est = soc_frac * 100.0f;

    /* ---------------------------------------------------------------------
     * 2. Passive Cell Balancing Algorithm
     * Traceability: bms_controller.slx -> BMS_Master_Controller -> Section 2
     * --------------------------------------------------------------------- */
    unsigned int i;
    for (i = 0U; i < BMS_NUM_CELLS; i++) {
        outputs->Bal_switches[i] = 0.0f;
    }

    float v_max = inputs->V_cells_meas[0];
    float v_min = inputs->V_cells_meas[0];
    unsigned int max_idx = 0U;

    for (i = 1U; i < BMS_NUM_CELLS; i++) {
        if (inputs->V_cells_meas[i] > v_max) {
            v_max = inputs->V_cells_meas[i];
            max_idx = i;
        }
        if (inputs->V_cells_meas[i] < v_min) {
            v_min = inputs->V_cells_meas[i];
        }
    }

    float delta_v = v_max - v_min;
    if ((delta_v > BMS_BAL_DELTA_VOLT_TH) && 
        (v_max >= BMS_BAL_MIN_CELL_VOLT) && 
        (inputs->I_pack_meas < BMS_BAL_MAX_CURRENT)) {
        outputs->Bal_switches[max_idx] = 1.0f;
    }

    /* ---------------------------------------------------------------------
     * 3. Thermal Management PID Controller
     * Traceability: bms_controller.slx -> BMS_Master_Controller -> Section 3
     * --------------------------------------------------------------------- */
    float err_temp = inputs->T_pack_meas - BMS_THERMAL_TARGET_TEMP;

    if (inputs->T_pack_meas >= BMS_THERMAL_COOLING_START) {
        state->pid_integral += (err_temp * BMS_SAMPLE_TIME_SEC);
        state->pid_integral = clamp_float(state->pid_integral, -50.0f, 50.0f);

        float deriv = (err_temp - state->prev_error) / BMS_SAMPLE_TIME_SEC;
        float duty_raw = (BMS_PID_KP * err_temp) + 
                         (BMS_PID_KI * state->pid_integral) + 
                         (BMS_PID_KD * deriv);

        outputs->Cooling_duty = clamp_float(duty_raw, 0.0f, 100.0f);
    } else {
        state->pid_integral = 0.0f;
        outputs->Cooling_duty = 0.0f;
    }
    state->prev_error = err_temp;

    /* ---------------------------------------------------------------------
     * 4. Stateflow FSM Safety & State Transitions
     * Traceability: bms_controller.slx -> Stateflow Safety FSM
     * --------------------------------------------------------------------- */
    int has_over_temp  = (inputs->T_pack_meas > BMS_PACK_MAX_TEMP);
    int has_over_curr  = (fabsf(inputs->I_pack_meas) > BMS_PACK_MAX_CURRENT);
    int has_over_volt  = 0;
    int has_under_volt = 0;

    for (i = 0U; i < BMS_NUM_CELLS; i++) {
        if (inputs->V_cells_meas[i] > BMS_CELL_MAX_VOLT) {
            has_over_volt = 1;
        }
        if (inputs->V_cells_meas[i] < BMS_CELL_MIN_VOLT) {
            has_under_volt = 1;
        }
    }

    if (has_over_temp || has_over_volt || has_under_volt || has_over_curr) {
        state->fsm_state = BMS_STATE_FAULT_CUTOFF;
    } else {
        if (state->fsm_state == BMS_STATE_FAULT_CUTOFF) {
            /* Latch fault state until reset */
        } else if (inputs->T_pack_meas >= BMS_THERMAL_COOLING_START) {
            state->fsm_state = BMS_STATE_THERMAL_MGMT;
        } else if (inputs->I_pack_meas < -0.5f) {
            state->fsm_state = BMS_STATE_CHARGING;
        } else if (inputs->I_pack_meas > 0.5f) {
            state->fsm_state = BMS_STATE_DISCHARGING;
        } else {
            state->fsm_state = BMS_STATE_STANDBY;
        }
    }

    /* Output High-Voltage Relay Cutoff Signal */
    if (state->fsm_state == BMS_STATE_FAULT_CUTOFF) {
        outputs->HV_Relay_State = 0.0f; /* OPEN / CUTOFF */
    } else {
        outputs->HV_Relay_State = 1.0f; /* CLOSED / NORMAL */
    }

    outputs->State_id = (float)state->fsm_state;
}
