public with sharing class FlowCreateAccountContact {

    public class Request {
        @InvocableVariable(required=true)
        public String firstName;

        @InvocableVariable(required=true)
        public String lastName;

        @InvocableVariable(required=true)
        public String email;
    }

    public class Response {
        @InvocableVariable
        public String message;
    }

    @InvocableMethod(
        label='Create Account and Contact'
        description='Creates Account and Contact from Flow'
    )
    public static List<Response> createRecords(List<Request> requests) {
        List<Response> responses = new List<Response>();

        for (Request req : requests) {
            Response res = new Response();

            try {
                Account acc = new Account(
                    Name = req.firstName + ' ' + req.lastName + ' Account'
                );
                insert acc;

                Contact con = new Contact(
                    FirstName = req.firstName,
                    LastName = req.lastName,
                    Email = req.email,
                    AccountId = acc.Id
                );
                insert con;

                res.message = 'Success';
            } catch (Exception e) {
                res.message = 'Error: ' + e.getMessage();
            }

            responses.add(res);
        }

        return responses;
    }
}