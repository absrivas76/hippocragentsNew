public with sharing class DataCloudRiskScoreController {
    
    /**
     * Fetches risk score and aggregated data from Data Cloud Calculated Insight
     * @param appointmentId - ServiceAppointment record Id
     * @return Map containing risk score and patient history data
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getRiskScoreFromDataCloud(Id appointmentId) {
        Map<String, Object> result = new Map<String, Object>();
        
        try {
            // Get the ServiceAppointment to find the AccountId
            ServiceAppointment appt = [
                SELECT Id, AccountId, Reminder_Sent__c, Attendance_Status__c,
                       Account.Previous_No_Shows__c
                FROM ServiceAppointment 
                WHERE Id = :appointmentId 
                LIMIT 1
            ];
            
            if (appt.AccountId == null) {
                result.put('error', 'No patient account linked to this appointment');
                return result;
            }
            
            // Query Data Cloud Calculated Insight
            // Note: Replace table name and field names with your actual Data Cloud insight names
            String query = 'SELECT ' +
                'risk_score__c, ' +
                'patient_id__c ' +
                'FROM Patient_Appointment_Insight__cio ' +
                'WHERE patient_id__c = :accountId ' +
                'LIMIT 1';
            
            // Execute Data Cloud query via Data Cloud Query API
            List<Map<String, Object>> dcResults = queryDataCloud(query, appt.AccountId);
            
            if (!dcResults.isEmpty()) {
                Map<String, Object> dcData = dcResults[0];
                result.put('riskScore', dcData.get('risk_score__c'));
                result.put('previousNoShows', appt.Account?.Previous_No_Shows__c);
                result.put('reminderSent', appt.Reminder_Sent__c);
                result.put('success', true);
            } else {
                // Fallback to formula field if Data Cloud data not available
                result.put('error', 'No Data Cloud data found. Using formula field as fallback.');
                result.put('useFallback', true);
            }
            
        } catch (Exception e) {
            result.put('error', e.getMessage());
            result.put('useFallback', true);
            System.debug('Error fetching Data Cloud risk score: ' + e.getMessage());
        }
        
        return result;
    }
    
    /**
     * Query Data Cloud using Connect API
     * Defensive parsing: safely convert rowData values to expected types (Decimal, Id, String)
     */
    private static List<Map<String, Object>> queryDataCloud(String query, Id accountId) {
        List<Map<String, Object>> results = new List<Map<String, Object>>();
        
        try {
            // Build the query with the account ID parameter
            String finalQuery = query.replace(':accountId', '\'' + accountId + '\'');
            
            System.debug('Executing Data Cloud query: ' + finalQuery);
            
            // Use Connect API to query Data Cloud
            ConnectApi.CdpQueryInput queryInput = new ConnectApi.CdpQueryInput();
            queryInput.sql = finalQuery;
            ConnectApi.CdpQueryOutputV2 response = ConnectApi.CdpQuery.queryAnsiSqlV2(queryInput);
            
            System.debug('Query response: ' + response);
            
            // Process the returned rows
            if (response != null && response.data != null && !response.data.isEmpty()) {
                System.debug('Query returned ' + response.data.size() + ' rows');
                
                // Parse each row - rowData is a List<Object> in column order
                for (Object row1 : response.data) {
                    ConnectApi.CdpQueryV2Row row = (ConnectApi.CdpQueryV2Row)row1;
                    if (row.rowData != null && row.rowData.size() >= 2) {
                        Map<String, Object> resultRow = new Map<String, Object>();
                        
                        // Defensive extraction for risk_score__c (expected numeric) and patient_id__c (expected Id/string)
                        Object rawRisk = row.rowData[0];
                        Object rawPatient = row.rowData[1];
                        
                        Decimal parsedRisk;
                        try {
                            if (rawRisk == null) {
                                parsedRisk = null;
                            } else if (rawRisk instanceof Decimal) {
                                parsedRisk = (Decimal) rawRisk;
                            } else if (rawRisk instanceof Double) {
                                parsedRisk = Decimal.valueOf(String.valueOf((Double)rawRisk));
                            } else if (rawRisk instanceof Integer) {
                                parsedRisk = Decimal.valueOf(String.valueOf((Integer)rawRisk));
                            } else {
                                parsedRisk = Decimal.valueOf(String.valueOf(rawRisk));
                            }
                        } catch (Exception ex) {
                            parsedRisk = null;
                            System.debug('Failed to parse risk_score__c: ' + ex.getMessage());
                        }
                        
                        String parsedPatientId;
                        try {
                            if (rawPatient == null) {
                                parsedPatientId = null;
                            } else {
                                parsedPatientId = String.valueOf(rawPatient).trim();
                            }
                        } catch (Exception ex) {
                            parsedPatientId = null;
                            System.debug('Failed to parse patient_id__c: ' + ex.getMessage());
                        }
                        
                        resultRow.put('risk_score__c', parsedRisk);
                        resultRow.put('patient_id__c', parsedPatientId);
                        
                        System.debug('Extracted risk_score__c: ' + parsedRisk);
                        System.debug('Extracted patient_id__c: ' + parsedPatientId);
                        
                        results.add(resultRow);
                    } else {
                        System.debug('Skipping row due to insufficient columns or null rowData');
                    }
                }
                
                System.debug('Successfully parsed ' + results.size() + ' result rows');
            } else {
                System.debug('No data returned from Data Cloud query');
            }
            
        } catch (Exception e) {
            System.debug('Error querying Data Cloud: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            // Return empty list to trigger fallback
        }
        
        return results;
    }
    
    /**
     * Alternative approach: Get risk score from Service Appointment formula field
     * Use this as fallback when Data Cloud query is not available
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getRiskScoreFromFormula(Id appointmentId) {
        Map<String, Object> result = new Map<String, Object>();
        
        try {
            ServiceAppointment appt = [
                SELECT Id, 
                       Risk_Score__c,
                       Reminder_Sent__c,
                       Account.Previous_No_Shows__c
                FROM ServiceAppointment 
                WHERE Id = :appointmentId 
                LIMIT 1
            ];
            
            result.put('riskScore', appt.Risk_Score__c);
            result.put('previousNoShows', appt.Account?.Previous_No_Shows__c);
            result.put('reminderSent', appt.Reminder_Sent__c);
            result.put('success', true);
            
        } catch (Exception e) {
            result.put('error', e.getMessage());
            System.debug('Error fetching formula risk score: ' + e.getMessage());
        }
        
        return result;
    }
}