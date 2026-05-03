public without sharing class GetNearbyHospitalsWhatsappInvocable {

    public class Request {
        @InvocableVariable(required=true)
        public String phoneNumber;
    }

    public class Response {
        @InvocableVariable
        public String hospitalNames;
    }

    @InvocableMethod(
        label='Get Nearby Hospitals By Account Phone'
        description='Gets nearby hospitals based on the address of the account found by phone number'
    )
    public static List<Response> getNearbyHospitals(List<Request> requests) {
        List<Response> responses = new List<Response>();

        for (Request req : requests) {
            Response res = new Response();
            res.hospitalNames = '';

            if (req == null || String.isBlank(req.phoneNumber)) {
                responses.add(res);
                continue;
            }

            String inputPhone = req.phoneNumber.trim();

            List<Account> matchedAccounts = [
                SELECT Id, Name, Phone, BillingStreet, BillingCity, BillingState, BillingPostalCode, BillingCountry
                FROM Account
                WHERE Phone = :inputPhone
                LIMIT 1
            ];
			System.debug(matchedAccounts[0].Id);
            if (matchedAccounts.isEmpty()) {
                responses.add(res);
                continue;
            }

            Account userAccount = matchedAccounts[0];

            List<HealthcareFacility> facilities = [
                SELECT Id, Name, AccountId,
                       Account.BillingStreet,
                       Account.BillingCity,
                       Account.BillingState,
                       Account.BillingPostalCode,
                       Account.BillingCountry
                FROM HealthcareFacility
                WHERE AccountId != null
                LIMIT 2000
            ];

            Set<String> hospitalNames = new Set<String>();

            for (HealthcareFacility hf : facilities) {
                if (hf.AccountId == null || hf.Account == null) {
                    continue;
                }

                Boolean isNearby = false;

                if (!String.isBlank(userAccount.BillingPostalCode) &&
                    userAccount.BillingPostalCode == hf.Account.BillingPostalCode) {
                    isNearby = true;
                } else if (!String.isBlank(userAccount.BillingCity) &&
                           !String.isBlank(userAccount.BillingState) &&
                           userAccount.BillingCity == hf.Account.BillingCity &&
                           userAccount.BillingState == hf.Account.BillingState) {
                    isNearby = true;
                }

                if (isNearby && !String.isBlank(hf.Name)) {
                    hospitalNames.add(hf.Name);
                }
            }

            res.hospitalNames = String.join(new List<String>(hospitalNames), '\n');
            responses.add(res);
        }

        return responses;
    }
}