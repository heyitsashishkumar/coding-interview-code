// Video 6: makes the sales rep for the demo. Arjun Mehta is made up: an active
// Standard User whose manager is you (the user running this script). If he's
// already in your org, it switches him back on, so run it again after each demo.
// Run this on its own: changing a User's IsActive and touching Opportunities in
// one transaction is exactly the Mixed DML error the video is about.
// Then run reset.apex to give him his deals.
List<User> found = [SELECT Id, IsActive FROM User WHERE FirstName = 'Arjun' AND LastName = 'Mehta' LIMIT 1];
List<UserLicense> licences = [SELECT TotalLicenses, UsedLicenses FROM UserLicense WHERE Name = 'Salesforce' LIMIT 1];
Boolean needsLicence = found.isEmpty() || !found[0].IsActive;
Boolean licenceFree = !licences.isEmpty() && licences[0].UsedLicenses < licences[0].TotalLicenses;
if (needsLicence && !licenceFree) {
    String used = licences.isEmpty() ? 'no' : licences[0].UsedLicenses + ' of ' + licences[0].TotalLicenses;
    System.debug('No free Salesforce licence (' + used + ' used), so Arjun was not made. See the README.');
} else {
    User arjun = found.isEmpty() ? new User() : found[0];
    if (arjun.Id == null) {
        Profile standardUser = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        arjun.FirstName = 'Arjun';
        arjun.LastName = 'Mehta';
        arjun.Alias = 'amehta';
        arjun.Title = 'Sales Executive';
        arjun.Email = 'arjun.mehta@example.com';
        // Usernames are unique across every Salesforce org, so this one uses your org's ID
        arjun.Username = 'arjun.mehta.' + UserInfo.getOrganizationId() + '@example.com';
        arjun.ProfileId = standardUser.Id;
        arjun.TimeZoneSidKey = 'Asia/Kolkata';
        arjun.LocaleSidKey = 'en_IN';
        arjun.LanguageLocaleKey = 'en_US';
        arjun.EmailEncodingKey = 'UTF-8';
    }
    arjun.IsActive = true;
    arjun.ManagerId = UserInfo.getUserId();
    Database.DMLOptions options = new Database.DMLOptions();
    options.EmailHeader.triggerUserEmail = false; // he's made up: no welcome email
    Boolean isNew = arjun.Id == null;
    // With DMLOptions, a failed save doesn't throw, so check the result
    Database.SaveResult result = isNew ? Database.insert(arjun, options) : Database.update(arjun, options);
    if (result.isSuccess()) {
        System.debug('Arjun Mehta ' + (isNew ? 'made' : 'switched back on') + ': active Standard User, his manager is you');
    } else {
        Database.Error error = result.getErrors()[0];
        System.debug('Arjun was not saved: ' + error.getStatusCode() + ': ' + error.getMessage());
    }
}
