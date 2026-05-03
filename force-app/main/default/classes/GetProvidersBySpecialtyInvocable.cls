public without sharing class GetProvidersBySpecialtyInvocable {
    
    public class Request {
        @InvocableVariable(required=true)
        public String specialtyName;
    }

    public class Response {
        @InvocableVariable
        public String providerNames;
    }

    @InvocableMethod(
        label='Get Provider Names By Specialty Name'
        description='Find Care Specialty by name and return provider names as plain text'
    )
    public static List<Response> getProvidersBySpecialty(List<Request> requests) {
        List<Response> responses = new List<Response>();

        if (requests == null || requests.isEmpty()) {
            return responses;
        }

        for (Request req : requests) {
            Response res = new Response();
            res.providerNames = '';

            if (req == null || String.isBlank(req.specialtyName)) {
                responses.add(res);
                continue;
            }

            String searchText = '%' + req.specialtyName.trim() + '%';

            List<CareSpecialty> specialties = [
                SELECT Id, Name
                FROM CareSpecialty
                WHERE Name LIKE :searchText
                LIMIT 200
            ];

            if (specialties.isEmpty()) {
                res.providerNames = '';
                responses.add(res);
                continue;
            }

            Set<Id> specialtyIds = new Set<Id>();
            for (CareSpecialty cs : specialties) {
                specialtyIds.add(cs.Id);
            }

            List<CareProviderFacilitySpecialty> providerSpecialties = [
                SELECT Id, Name, SpecialtyId
                FROM CareProviderFacilitySpecialty
                WHERE SpecialtyId IN :specialtyIds
                LIMIT 2000
            ];

            Set<String> providerNames = new Set<String>();
            for (CareProviderFacilitySpecialty rec : providerSpecialties) {
                if (!String.isBlank(rec.Name)) {
                    providerNames.add(rec.Name);
                }
            }

            res.providerNames = String.join(new List<String>(providerNames), ', ');
            responses.add(res);
        }

        return responses;
    }
}