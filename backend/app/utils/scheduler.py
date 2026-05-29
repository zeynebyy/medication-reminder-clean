"""
Background scheduler for reminder processing.
"""
import logging
from apscheduler.schedulers.background import BackgroundScheduler
from apscheduler.triggers.interval import IntervalTrigger
from sqlalchemy.orm import Session

from app.core.config import settings
from app.core.database import SessionLocal
from app.services.reminder_service import ReminderService

logger = logging.getLogger(__name__)


class ReminderScheduler:
    """Scheduler for processing reminders."""
    
    def __init__(self):
        self.scheduler = BackgroundScheduler()
        self.is_running = False
    
    def process_reminders(self):
        """Job function to process pending reminders."""
        db: Session = SessionLocal()
        try:
            reminder_service = ReminderService(db)
            triggered = reminder_service.process_triggered_reminders()
            
            if triggered:
                logger.info(f"Processed {len(triggered)} reminders")
                # Here you would integrate with push notification service
                # For now, just log the triggered reminders
                for reminder in triggered:
                    logger.info(
                        f"Reminder triggered: medication_id={reminder.medication_id}, "
                        f"time={reminder.reminder_time}, next={reminder.next_trigger_at}"
                    )
        except Exception as e:
            logger.error(f"Error processing reminders: {e}")
        finally:
            db.close()
    
    def start(self):
        """Start the scheduler."""
        if not self.is_running:
            # Schedule reminder check job
            self.scheduler.add_job(
                self.process_reminders,
                trigger=IntervalTrigger(minutes=settings.REMINDER_CHECK_INTERVAL_MINUTES),
                id="reminder_processor",
                name="Process pending reminders",
                replace_existing=True,
            )
            
            self.scheduler.start()
            self.is_running = True
            logger.info(f"Reminder scheduler started (interval: {settings.REMINDER_CHECK_INTERVAL_MINUTES} minutes)")
    
    def shutdown(self):
        """Shutdown the scheduler."""
        if self.is_running:
            self.scheduler.shutdown()
            self.is_running = False
            logger.info("Reminder scheduler stopped")


# Global scheduler instance
scheduler = ReminderScheduler()


def start_scheduler():
    """Start the global scheduler."""
    scheduler.start()


def stop_scheduler():
    """Stop the global scheduler."""
    scheduler.shutdown()
