public class AppointmentReminderService {

    public static void sendTomorrowReminders() {
        Date tomorrow = Date.today().addDays(1);
        Datetime startOfTomorrow = Datetime.newInstance(tomorrow, Time.newInstance(0, 0, 0, 0));
        Datetime endOfTomorrow = Datetime.newInstance(tomorrow, Time.newInstance(23, 59, 59, 999));

        List<ServiceAppointment> appointments = [
            SELECT Id,
                   AppointmentNumber,
                   EarliestStartTime,
                   DueDate,
                   AccountId
            FROM ServiceAppointment
            WHERE EarliestStartTime >= :startOfTomorrow
              AND EarliestStartTime <= :endOfTomorrow
              AND AccountId != null
        ];

        if (appointments.isEmpty()) {
            System.debug('No appointments found for tomorrow.');
            return;
        }

        Set<Id> accountIds = new Set<Id>();
        for (ServiceAppointment sa : appointments) {
            accountIds.add(sa.AccountId);
        }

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
                System.debug('Skipping invalid phone for Account: ' + a.Id);
                continue;
            }

            String appointmentDateTime = sa.EarliestStartTime != null
                ? sa.EarliestStartTime.format('dd MMM yyyy hh:mm a')
                : '';

            String messageBody =
                'Hi ' + a.Name + ',\n' +
                'This is a reminder for your upcoming service appointment' +
                (String.isBlank(appointmentDateTime) ? '.' : ' on ' + appointmentDateTime + '.') +
                '\nAppointment Number: ' + sa.AppointmentNumber +
                '\nPlease contact us if you need to reschedule.';

            TwilioWhatsAppService.sendWhatsAppMessage(
                toNumber,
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