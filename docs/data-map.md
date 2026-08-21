# Data map MVP

| Data | Class | Purpose | Local | Server/provider | Default retention | User control |
|---|---|---|---|---|---|---|
| Email | Personal | Account and recovery | Secure session metadata | Primary DB; never AI | Account lifetime | Export/delete |
| Password | Credential | Authentication | Never stored | scrypt hash + salt | Account lifetime | Change/delete |
| Access/refresh token | Credential | Session | Platform secure storage | Refresh hash only | 15 min / 30 days | Logout/device revoke |
| Goal/timezone/weekly minutes | Personal | Planner | Yes | Sync when enabled | Account lifetime | Edit/export/delete |
| Tutor/writing text | Sensitive | Feedback | Draft/history by user choice | Transient request; provider only when enabled | No server storage in MVP | Clear local/delete account |
| Transcript | Sensitive | Voice feedback | P1, explicit | P1, explicit policy | Transcript-only option | Per-session/all delete |
| Raw audio | Sensitive | STT/feedback | Temporary | Not implemented in MVP | Delete after processing by default | Explicit save/delete |
| Vocabulary/errors/reviews | Personal | SRS and progress | Yes | Event sync | Account lifetime/tombstone | Edit/export/delete |
| Operational request id/error category | Operational | Reliability/abuse | No | Logs without payload | Short, operator-defined | Covered by account policy where linkable |
| Product event category/version | Product | Learning outcome analytics | Optional queue | Allowlisted only | Limited, documented | Analytics choice where required |

Перед подключением каждого SDK/provider владелец обязан дополнить фактический processor, регион, legal basis, subprocessor list, encryption, retention и deletion API. Желаемый Zero Data Retention нельзя описывать как действующий режим без подтверждения поставщика.

