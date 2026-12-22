// Tests ReassignDealsTrigger and ReassignDealsJob (video 6): open deals move to
// the manager and closed ones stay, 201 reps deactivated in one update (the
// trigger runs as 200 + 1, so two jobs), two reps with two managers in one
// update, a rep with no manager, and edits that aren't a deactivation. Users are
// inserted and deactivated inside System.runAs, so the test can also write
// Opportunities (tests allow mixed DML inside runAs).
@IsTest
private class ReassignDealsTriggerTest {
  @TestSetup
  static void makeRepsAndDeals() {
    User manager = newUser('Nikhil', 'Rao', null);
    User manager2 = newUser('Farah', 'Khan', null);
    System.runAs(new User(Id = UserInfo.getUserId())) {
      insert new List<User>{ manager, manager2 };
    }
    User arjun = newUser('Arjun', 'Mehta', manager.Id);
    User sara = newUser('Sara', 'Iyer', manager2.Id);
    User noManager = newUser('Dev', 'Joshi', null);
    System.runAs(new User(Id = UserInfo.getUserId())) {
      insert new List<User>{ arjun, sara, noManager };
    }

    Account sharma = new Account(Name = 'Sharma Traders');
    insert sharma;
    insert new List<Opportunity>{
      deal('Old Hardware', sharma.Id, arjun.Id, 'Closed Won'),
      deal('Cloud Migration', sharma.Id, arjun.Id, 'Qualification'),
      deal('Annual Support', sharma.Id, arjun.Id, 'Negotiation/Review'),
      deal('POS Upgrade', sharma.Id, arjun.Id, 'Proposal/Price Quote'),
      deal('Store Rollout', null, sara.Id, 'Prospecting'),
      deal('Kiosk Pilot', null, noManager.Id, 'Prospecting')
    };
  }

  @IsTest
  static void movesOpenDealsToManagerAndKeepsClosedOnes() {
    User arjun = findUser('Mehta');
    User manager = findUser('Rao');

    Test.startTest();
    deactivate(new List<User>{ arjun });
    Test.stopTest(); // the Queueable runs here

    Assert.areEqual(3, ownedBy(manager.Id, false));
    Assert.areEqual(0, ownedBy(arjun.Id, false));
    Assert.areEqual(1, ownedBy(arjun.Id, true), 'Old Hardware stays');
    List<Task> tasks = [SELECT Subject, OwnerId FROM Task];
    Assert.areEqual(1, tasks.size());
    Assert.areEqual(manager.Id, tasks[0].OwnerId);
    Assert.areEqual('Review 3 deals from Arjun Mehta', tasks[0].Subject);
  }

  @IsTest
  static void deactivates201RepsInOneUpdate() {
    User manager = findUser('Rao');
    List<User> reps = new List<User>();
    for (Integer i = 1; i <= 201; i++) {
      reps.add(newUser('Rep', 'Bulk' + i, manager.Id));
    }
    System.runAs(new User(Id = UserInfo.getUserId())) {
      insert reps;
    }
    List<Opportunity> deals = new List<Opportunity>();
    List<User> leaving = new List<User>();
    for (User rep : reps) {
      deals.add(deal('Deal ' + rep.LastName, null, rep.Id, 'Prospecting'));
      leaving.add(new User(Id = rep.Id));
    }
    insert deals;

    Test.startTest();
    deactivate(leaving); // 201 users: the trigger runs as 200 + 1
    Test.stopTest(); // both queued jobs run here

    Assert.areEqual(201, ownedBy(manager.Id, false));
    Assert.areEqual(
      201,
      [SELECT COUNT() FROM Task WHERE OwnerId = :manager.Id]
    );
    Assert.areEqual(
      2,
      [
        SELECT COUNT()
        FROM AsyncApexJob
        WHERE ApexClass.Name = 'ReassignDealsJob'
      ],
      'one job per 200-user chunk'
    );
  }

  @IsTest
  static void twoRepsWithTwoManagersInOneUpdate() {
    User arjun = findUser('Mehta');
    User sara = findUser('Iyer');

    Test.startTest();
    deactivate(new List<User>{ arjun, sara });
    Test.stopTest();

    Assert.areEqual(3, ownedBy(findUser('Rao').Id, false));
    Assert.areEqual(1, ownedBy(findUser('Khan').Id, false));
    Assert.areEqual(2, [SELECT COUNT() FROM Task]);
  }

  @IsTest
  static void repWithNoManagerKeepsDeals() {
    User dev = findUser('Joshi');

    Test.startTest();
    deactivate(new List<User>{ dev });
    Test.stopTest();

    Assert.areEqual(1, ownedBy(dev.Id, false));
    Assert.areEqual(0, [SELECT COUNT() FROM Task]);
  }

  @IsTest
  static void otherEditsMoveNothing() {
    User arjun = findUser('Mehta');

    Test.startTest();
    System.runAs(new User(Id = UserInfo.getUserId())) {
      arjun.Title = 'Senior Sales Executive';
      update arjun;
    }
    Test.stopTest();

    Assert.areEqual(3, ownedBy(arjun.Id, false));
    Assert.areEqual(0, [SELECT COUNT() FROM Task]);
  }

  private static void deactivate(List<User> reps) {
    System.runAs(new User(Id = UserInfo.getUserId())) {
      for (User rep : reps) {
        rep.IsActive = false;
      }
      update reps;
    }
  }

  private static Integer ownedBy(Id ownerId, Boolean closed) {
    return [
      SELECT COUNT()
      FROM Opportunity
      WHERE OwnerId = :ownerId AND IsClosed = :closed
    ];
  }

  private static User findUser(String lastName) {
    return [
      SELECT Id, IsActive
      FROM User
      WHERE LastName = :lastName AND Email LIKE '%@coding06.example.com'
      LIMIT 1
    ];
  }

  private static Id standardUserProfileId;

  private static User newUser(String firstName, String lastName, Id managerId) {
    if (standardUserProfileId == null) {
      // One query however many users a test makes (201 in the bulk test)
      standardUserProfileId = [
        SELECT Id
        FROM Profile
        WHERE Name = 'Standard User'
      ]
      .Id;
    }
    String alias = (firstName.left(1) + lastName).left(8).toLowerCase();
    return new User(
      FirstName = firstName,
      LastName = lastName,
      Alias = alias,
      Email = alias + '@coding06.example.com',
      Username = alias +
        '.' +
        UserInfo.getOrganizationId() +
        '@coding06.example.com',
      ProfileId = standardUserProfileId,
      ManagerId = managerId,
      TimeZoneSidKey = 'Asia/Kolkata',
      LocaleSidKey = 'en_IN',
      LanguageLocaleKey = 'en_US',
      EmailEncodingKey = 'UTF-8'
    );
  }

  private static Opportunity deal(
    String name,
    Id accountId,
    Id ownerId,
    String stage
  ) {
    return new Opportunity(
      Name = name,
      AccountId = accountId,
      OwnerId = ownerId,
      StageName = stage,
      CloseDate = Date.today().addDays(30),
      Amount = 10000
    );
  }
}
