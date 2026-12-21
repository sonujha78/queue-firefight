# Postmortem: Broker disk usage high (21 December 2026)

## Impact
Each broker reached about 216 MB against a 200 MB lab budget. No outage.

## Root cause
audit.events had time retention only, so a flood could grow without a size limit.

## Resolution
Added retention.bytes (20 MB per partition) and segment.bytes (10 MB).
Usage fell to about 91 MB and the alert cleared.

## Action items
- Require a size limit for every new topic in code review.
