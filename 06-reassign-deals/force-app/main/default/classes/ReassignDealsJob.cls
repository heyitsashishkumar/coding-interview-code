// Video 6, the fix's second half: a Queueable that moves a deactivated rep's
// OPEN Opportunities to their manager and gives the manager one Task per rep.
// It runs in its own transaction, after the User update has been saved.
public class ReassignDealsJob implements Queueable {
  private Map<Id, Id> managerByRep;

  public ReassignDealsJob(Map<Id, Id> managerByRep) {
    this.managerByRep = managerByRep;
  }

  public void execute(QueueableContext context) {
    // QUERY once: only open deals; closed ones keep their owner
    List<Opportunity> deals = [
      SELECT Id, OwnerId
      FROM Opportunity
      WHERE OwnerId IN :managerByRep.keySet() AND IsClosed = FALSE
    ];

    // COMPUTE: new owner for each deal, and how many each rep handed over
    Map<Id, Integer> movedByRep = new Map<Id, Integer>();
    for (Opportunity opp : deals) {
      Id rep = opp.OwnerId;
      Integer moved = movedByRep.containsKey(rep) ? movedByRep.get(rep) : 0;
      movedByRep.put(rep, moved + 1);
      opp.OwnerId = managerByRep.get(rep);
    }

    // One Task per rep, owned by the manager (WhoId can't be a User)
    List<Task> tasks = new List<Task>();
    for (User rep : [
      SELECT Id, Name
      FROM User
      WHERE Id IN :movedByRep.keySet()
    ]) {
      tasks.add(
        new Task(
          OwnerId = managerByRep.get(rep.Id),
          Subject = 'Review ' +
            movedByRep.get(rep.Id) +
            ' deals from ' +
            rep.Name,
          ActivityDate = Date.today(),
          Priority = 'High'
        )
      );
    }

    // SAVE: one DML for the deals, one for the tasks
    update deals;
    insert tasks;
  }
}
