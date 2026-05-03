global class DailyAppointmentReminderScheduler implements Schedulable {
    global void execute(SchedulableContext sc) {
        AppointmentReminderService.sendTomorrowReminders();
    }
}