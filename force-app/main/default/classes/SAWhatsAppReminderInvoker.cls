public class SAWhatsAppReminderInvoker {

    public class ReminderRequest {
        @InvocableVariable(required=true)
        public List<Id> serviceAppointmentIds;

        @InvocableVariable(required=false)
        public String customMessage;
    }

    @InvocableMethod(
        label='Send WhatsApp Appointment Reminder'
        description='Sends WhatsApp reminder messages to patients for upcoming service appointments.'
    )
    public static void sendAppointmentReminders(List<ReminderRequest> requests) {
        if (requests == null || requests.isEmpty()) return;

        ReminderRequest req = requests[0];
        if (req.serviceAppointmentIds == null || req.serviceAppointmentIds.isEmpty()) return;

        List<ServiceAppointment> appointments = [
            SELECT Id, AppointmentNumber, EarliestStartTime, DueDate, AccountId
            FROM ServiceAppointment
            WHERE Id IN :req.serviceAppointmentIds
        ];

        Set<Id> accountIds = new Set<Id>();
        for (ServiceAppointment sa : appointments) {
            if (sa.AccountId != null) {
                accountIds.add(sa.AccountId);
            }
        }

        if (accountIds.isEmpty()) return;

        Map<Id, Account> accountMap = new Map<Id, Account>([
            SELECT Id, Name, Phone, PersonMobilePhone
            FROM Account
            WHERE Id IN :accountIds
        ]);

        for (ServiceAppointment sa : appointments) {
            Account a = accountMap.get(sa.AccountId);
            if (a == null) continue;

            String rawPhone = !String.isBlank(a.PersonMobilePhone) ? a.PersonMobilePhone : a.Phone;
            String toNumber = formatIndianWhatsAppNumber(rawPhone);

            if (String.isBlank(toNumber)) {
                System.debug('Invalid or missing phone for Account: ' + a.Id);
                continue;
            }

            String appointmentDateTime = '';
            if (sa.EarliestStartTime != null) {
                appointmentDateTime = sa.EarliestStartTime.format('dd MMM yyyy hh:mm a');
            } else if (sa.DueDate != null) {
                appointmentDateTime = String.valueOf(sa.DueDate);
            }

            String messageBody = !String.isBlank(req.customMessage)
                ? 'Hi ' + a.Name + ',\n' + req.customMessage
                : 'Hi ' + a.Name + ',\n' +
                  'This is a reminder for your upcoming service appointment' +
                  (String.isBlank(appointmentDateTime) ? '.' : ' on ' + appointmentDateTime + '.') +
                  '\nAppointment Number: ' + sa.AppointmentNumber +
                  '\nPlease contact us if you need to reschedule.';

            TwilioWhatsAppService.sendWhatsAppMessage(
                toNumber,
                //'whatsapp:+918600522418',
                'whatsapp:+14155238886',
                messageBody
            );
        }
    }

    private static String formatIndianWhatsAppNumber(String phone) {
        if (String.isBlank(phone)) return null;

        String cleaned = phone.replaceAll('[^0-9]', '');

        if (cleaned.length() == 10) {
            return 'whatsapp:+91' + cleaned;
        }

        if (cleaned.length() == 12 && cleaned.startsWith('91')) {
            return 'whatsapp:+' + cleaned;
        }

        return null;
    }
}