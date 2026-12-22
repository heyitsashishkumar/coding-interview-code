// Video 6: the Task trap - can a Task's WhoId (the "Name" field) point at a User?
User arjun = [SELECT Id, ManagerId FROM User WHERE FirstName = 'Arjun' AND LastName = 'Mehta' LIMIT 1];
Task t = new Task(OwnerId = arjun.ManagerId, Subject = 'Review deals from Arjun Mehta', WhoId = arjun.Id);
try {
    insert t;
    System.debug('Task with WhoId = a User: saved');
    delete t;
} catch (DmlException e) {
    System.debug('Task with WhoId = a User: FAILED - ' + e.getDmlType(0) + ': ' + e.getDmlMessage(0) + ' ' + e.getDmlFieldNames(0));
}
