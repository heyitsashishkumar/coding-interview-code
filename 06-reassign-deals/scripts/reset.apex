// Video 6: puts the demo data back (run make-arjun.apex first, on its own).
// Sharma Traders: 4 deals owned by Arjun Mehta - 3 open, 1 Closed Won (Old Hardware).
// No open tasks from earlier runs.
User arjun = [SELECT Id FROM User WHERE FirstName = 'Arjun' AND LastName = 'Mehta' LIMIT 1];
delete [SELECT Id FROM Task WHERE Subject LIKE 'Review % deals from %'];
delete [SELECT Id FROM Opportunity WHERE Account.Name IN ('Sharma Traders', 'Gupta Stores')];
delete [SELECT Id FROM Contact WHERE Account.Name IN ('Sharma Traders', 'Gupta Stores')];
delete [SELECT Id FROM Account WHERE Name IN ('Sharma Traders', 'Gupta Stores')];
Account sharma = new Account(Name = 'Sharma Traders', Phone = '0120 455 0101', Industry = 'Retail');
insert sharma;
insert new List<Opportunity>{
    new Opportunity(Name = 'Old Hardware', AccountId = sharma.Id, OwnerId = arjun.Id, StageName = 'Closed Won', CloseDate = Date.today().addDays(-10), Amount = 20000),
    new Opportunity(Name = 'Cloud Migration', AccountId = sharma.Id, OwnerId = arjun.Id, StageName = 'Qualification', CloseDate = Date.today().addDays(30), Amount = 50000),
    new Opportunity(Name = 'Annual Support', AccountId = sharma.Id, OwnerId = arjun.Id, StageName = 'Negotiation/Review', CloseDate = Date.today().addDays(25), Amount = 30000),
    new Opportunity(Name = 'POS Upgrade', AccountId = sharma.Id, OwnerId = arjun.Id, StageName = 'Proposal/Price Quote', CloseDate = Date.today().addDays(20), Amount = 40000)
};
for (Opportunity o : [SELECT Name, StageName, Owner.Name FROM Opportunity WHERE AccountId = :sharma.Id ORDER BY Name]) {
    System.debug(o.Name + ' | ' + o.StageName + ' | ' + o.Owner.Name);
}
