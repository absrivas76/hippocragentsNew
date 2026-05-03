public without sharing class GetNearbyHospitalsInvocable {

    public class Request {
        @InvocableVariable
        public Id userId;
    }

    public class Response {
        @InvocableVariable
        public String hospitalNames;
    }

    @InvocableMethod(
        label='Get Nearby Hospitals'
        description='Gets nearby hospitals based on the current user account address by searching Healthcare Facility first'
    )
    public static List<Response> getNearbyHospitals(List<Request> requests) {
        List<Response> responses = new List<Response>();

        for (Request req : requests) {
            Response res = new Response();
            res.hospitalNames = '';

            Id targetUserId = (req != null && req.userId != null) ? req.userId : UserInfo.getUserId();

            User u = [
                SELECT Id, ContactId
                FROM User
                WHERE Id = :targetUserId
                LIMIT 1
            ];

            if (u.ContactId == null) {
                responses.add(res);
                continue;
            }

            Contact con = [
                SELECT Id, AccountId
                FROM Contact
                WHERE Id = :u.ContactId
                LIMIT 1
            ];

            if (con.AccountId == null) {
                responses.add(res);
                continue;
            }

            Account userAccount = [
                SELECT Id, BillingStreet, BillingCity, BillingState, BillingPostalCode, BillingCountry
                FROM Account
                WHERE Id = :con.AccountId
                LIMIT 1
            ];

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