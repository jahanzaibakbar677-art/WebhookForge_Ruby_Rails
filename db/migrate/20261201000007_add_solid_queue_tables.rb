# Solid Queue ships its own generator (`bin/rails solid_queue:install`)
# which, when run with database access, generates the full set of
# solid_queue_* tables (jobs, scheduled_executions, failed_executions,
# recurring_tasks, processes, semaphores, etc.) matching the installed
# gem version exactly. That generator could not be run in this build
# sandbox (no bundle install — see PROJECT_REPORT.md for why), so this
# migration intentionally does not hand-rebuild Solid Queue's internal
# schema by hand: doing so risks silently drifting from the gem's real
# schema. Run `bin/rails solid_queue:install:migrations` once bundle
# install has been run with network access, then `bin/rails db:migrate`.
class AddSolidQueueTables < ActiveRecord::Migration[7.1]
  def change
    # Intentionally left for `bin/rails solid_queue:install:migrations`.
  end
end
