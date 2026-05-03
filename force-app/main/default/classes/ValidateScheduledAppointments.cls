Global class ValidateScheduledAppointments {
    
    Global class Input {
        @InvocableVariable(required=true label='Patient Account ID')
        Global String accountId;
        
        @InvocableVariable(required=true label='Scheduled date and time')
        Global datetime scheduledStartDatetime;
        
         @InvocableVariable(required=true label='Service resource Id')
        Global String serviceResourceId;
    }
    
    Global class Output {
        @InvocableVariable(label='Status Message')
        Global Boolean message;
    }
    
    @InvocableMethod(label='Validate Appointment')
    Global static List<Output> validateAvailableTime(List<Input> inputs) {
        
        List<Output> results = new List<Output>();
        
        // Guard: empty call -> return one empty Output
        if (inputs == null || inputs.isEmpty()) {
            Output emptyOut = new Output();
            emptyOut.message = false;
            return new List<Output>{ emptyOut };
        }
        
        DateTime startDateTime = inputs[0].scheduledStartDatetime;
        DateTime endDateTime = inputs[0].scheduledStartDatetime.addMinutes(30);
        
        List<ServiceAppointment> patientConflicts = [
            SELECT Id
            FROM ServiceAppointment
            WHERE AccountId = : inputs[0].accountId
            AND FSSK__FSK_Assigned_Service_Resource__c = : inputs[0].serviceResourceId
              AND Status = 'Scheduled'
              AND SchedStartTime < :endDateTime
              AND SchedEndTime > :startDateTime
        ];
        
        Boolean patientFree = patientConflicts.isEmpty();

        Output out = new Output();
        out.message = patientFree;
        
        results.add(out);
        return results;   
    }
}