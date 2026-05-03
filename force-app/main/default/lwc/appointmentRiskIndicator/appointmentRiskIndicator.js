import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import getRiskScoreFromDataCloud from '@salesforce/apex/DataCloudRiskScoreController.getRiskScoreFromDataCloud';
import getRiskScoreFromFormula from '@salesforce/apex/DataCloudRiskScoreController.getRiskScoreFromFormula';
import RISK_SCORE_FIELD from '@salesforce/schema/ServiceAppointment.Risk_Score__c';
import REMINDER_SENT_FIELD from '@salesforce/schema/ServiceAppointment.Reminder_Sent__c';
import PREVIOUS_NO_SHOWS_FIELD from '@salesforce/schema/ServiceAppointment.Account.Previous_No_Shows__c';

export default class AppointmentRiskIndicator extends LightningElement {
    @api recordId;
    
    // Data from Data Cloud or fallback
    dataCloudRiskScore;
    dataCloudPreviousNoShows;
    dataCloudReminderSent;
    dataCloudTotalAppointments;
    dataCloudCompletedNoShows;
    dataCloudPatientAvgRisk;
    dataSource = 'Loading...';
    error;

    // Wire to get Data Cloud risk score data
    @wire(getRiskScoreFromDataCloud, { appointmentId: '$recordId' })
    wiredDataCloudData({ error, data }) {
        if (data) {
            if (data.success) {
                // Successfully got data from Data Cloud
                this.dataCloudRiskScore = data.riskScore;
                this.error = undefined;
            } else if (data.useFallback) {
                // Fallback to formula field
                this.loadFormulaFieldData();
            }
        } else if (error) {
            console.error('Error loading Data Cloud data:', error);
            this.loadFormulaFieldData();
        }
    }

    // Fallback: Wire to get formula field data
    @wire(getRecord, { 
        recordId: '$recordId', 
        fields: [RISK_SCORE_FIELD, REMINDER_SENT_FIELD, PREVIOUS_NO_SHOWS_FIELD]
    })
    appointment;

    // Load formula field data when Data Cloud is not available
    loadFormulaFieldData() {
        getRiskScoreFromFormula({ appointmentId: this.recordId })
            .then(result => {
                if (result.success) {
                    this.dataCloudRiskScore = result.riskScore;
                    this.dataCloudPreviousNoShows = result.previousNoShows;
                    this.dataCloudReminderSent = result.reminderSent;
                    this.dataSource = 'Formula Field (Fallback)';
                    this.error = undefined;
                } else {
                    this.error = result.error || 'Unable to load risk score data';
                }
            })
            .catch(error => {
                this.error = error.body?.message || 'Error loading fallback data';
                console.error('Error loading formula field data:', error);
            });
    }

    get riskScore() {
        // Prefer Data Cloud data, fallback to wire service
        if (this.dataCloudRiskScore !== undefined) {
            return this.dataCloudRiskScore;
        }
        return this.appointment.data?.fields.Risk_Score__c?.value || 0;
    }

    get riskLevel() {
        if (this.riskScore >= 60) return 'HIGH RISK';
        if (this.riskScore >= 30) return 'MEDIUM RISK';
        return 'LOW RISK';
    }

    get riskClass() {
        if (this.riskScore >= 60) return 'risk-high';
        if (this.riskScore >= 30) return 'risk-medium';
        return 'risk-low';
    }

    get previousNoShows() {
        // Prefer Data Cloud data
        if (this.dataCloudPreviousNoShows !== undefined) {
            return this.dataCloudPreviousNoShows;
        }
        return this.appointment.data?.fields.Account?.value?.fields?.Previous_No_Shows__c?.value || 0;
    }

    get reminderSent() {
        // Prefer Data Cloud data
        if (this.dataCloudReminderSent !== undefined) {
            return this.dataCloudReminderSent;
        }
        return this.appointment.data?.fields.Reminder_Sent__c?.value;
    }

    get totalAppointments() {
        return this.dataCloudTotalAppointments || 'N/A';
    }

    get completedNoShows() {
        return this.dataCloudCompletedNoShows || 'N/A';
    }

    get patientAvgRisk() {
        return this.dataCloudPatientAvgRisk ? Math.round(this.dataCloudPatientAvgRisk) : 'N/A';
    }

    get showDataCloudMetrics() {
        return this.dataCloudTotalAppointments !== undefined;
    }

    get recommendations() {
        const actions = [];
        if (!this.reminderSent) actions.push('📧 Send appointment reminder');
        if (this.previousNoShows > 2) actions.push('📞 Call patient to confirm');
        if (this.riskScore >= 60) {
            actions.push('⚠️ Add to high-risk monitoring list');
            actions.push('🔄 Consider overbooking this slot');
        }
        return actions;
    }

    get hasError() {
        return this.error !== undefined;
    }
}