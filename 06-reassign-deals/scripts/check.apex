// Video 6: who owns Sharma Traders' deals now, is Arjun active, and the manager's tasks.
User arjun = [SELECT IsActive FROM User WHERE FirstName = 'Arjun' AND LastName = 'Mehta' LIMIT 1];
System.debug('Arjun active: ' + arjun.IsActive);
for (Opportunity o : [SELECT Name, StageName, Owner.Name FROM Opportunity WHERE Account.Name = 'Sharma Traders' ORDER BY Name]) {
    System.debug(o.Name + ' | ' + o.StageName + ' | owner: ' + o.Owner.Name);
}
for (Task t : [SELECT Subject, Owner.Name FROM Task WHERE Subject LIKE 'Review % deals from %']) {
    System.debug('Task: ' + t.Subject + ' | owner: ' + t.Owner.Name);
}
for (AsyncApexJob j : [SELECT ApexClass.Name, Status, NumberOfErrors FROM AsyncApexJob WHERE ApexClass.Name = 'ReassignDealsJob' ORDER BY CreatedDate DESC LIMIT 1]) {
    System.debug('Last ReassignDealsJob: ' + j.Status + ', errors: ' + j.NumberOfErrors);
}
