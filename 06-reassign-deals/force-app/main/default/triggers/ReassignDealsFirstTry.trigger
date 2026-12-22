trigger ReassignDealsFirstTry on User(after update) {
  Map<Id, Id> managerByRep = new Map<Id, Id>();
  for (User u : Trigger.new) {
    if (!u.IsActive && Trigger.oldMap.get(u.Id).IsActive) {
      managerByRep.put(u.Id, u.ManagerId);
    }
  }
  List<Opportunity> deals = [
    SELECT Id, OwnerId
    FROM Opportunity
    WHERE OwnerId IN :managerByRep.keySet()
  ];
  for (Opportunity opp : deals) {
    opp.OwnerId = managerByRep.get(opp.OwnerId);
  }
  update deals;
}
// Video 6, the first try: when a rep is deactivated, hand their deals to their
// manager, all in the trigger itself. (Comment kept at the end so line numbers match the video.)
