output "detector_id" {
  description = "The ID of the GuardDuty detector in the delegated administrator account."
  value       = aws_guardduty_detector.this.id
}
