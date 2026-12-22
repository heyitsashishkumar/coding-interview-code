// Video 6: deactivates Arjun Mehta, as an admin would in Setup, and prints what happened.
User arjun = [SELECT Id, IsActive FROM User WHERE FirstName = 'Arjun' AND LastName = 'Mehta' LIMIT 1];
arjun.IsActive = false;
try {
    update arjun;
    System.debug('Arjun deactivated: saved');
} catch (DmlException e) {
    System.debug('Arjun deactivated: FAILED - ' + e.getDmlType(0) + ': ' + e.getDmlMessage(0));
}
