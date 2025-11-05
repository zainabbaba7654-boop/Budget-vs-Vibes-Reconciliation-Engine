## Financial Behavior Tracking Contracts

### Summary

This PR introduces two core smart contracts that enable users to monitor and manage their spending behavior on the Stacks blockchain:

1. **impulse-buy-precrime** - Pattern detection system that flags repeated "little treat" purchases
2. **subscription-amnesia-auditor** - Comprehensive subscription tracking and trial conversion monitoring

### Contracts

#### impulse-buy-precrime.clar (302 lines)

A preventive system that identifies and tracks patterns of impulse buying behavior.

**Key Features:**
- Automatic detection of repeated "little treat" purchases (threshold: 3 consecutive)
- User-specific purchase history with immutable on-chain records
- Multi-level severity alerts (medium, high, critical) based on spending patterns
- Configurable thresholds for pattern detection and alerts
- Purchase acknowledgment and statistics tracking

**Public Functions:**
- `track-purchase` - Record a new purchase with description and amount
- `trigger-alert` - Manually trigger an alert for a user
- `acknowledge-alert` - Mark an alert as acknowledged
- `reset-user-stats` - Reset user statistics
- `toggle-contract` - Enable/disable contract (owner only)

**Read-Only Functions:**
- `get-purchase` - Retrieve purchase details
- `get-user-statistics` - Get comprehensive user stats
- `get-purchase-count` - Get total purchases for a user
- `get-consecutive-treats` - Check current consecutive treat count
- `get-alert-status` - Check if user has active alerts
- `check-pattern` - Analyze spending patterns
- `is-contract-active` - Check contract status
- `get-total-purchases` - Global purchase counter
- `get-total-alerts` - Global alert counter

#### subscription-amnesia-auditor.clar (430 lines)

Monitors and tracks subscription services with emphasis on forgotten trial conversions.

**Key Features:**
- Trial subscription registration with customizable duration
- Automatic tracking of trial-to-paid conversions
- Forgotten trial detection (trials that convert after expiration)
- Payment recording and revenue tracking
- Health score calculation based on spending
- Auto-renew toggle functionality
- Subscription notes for user reference

**Public Functions:**
- `register-trial` - Register a new trial subscription
- `convert-to-paid` - Convert trial to paid subscription
- `cancel-subscription` - Cancel active or trial subscription
- `record-payment` - Record a subscription payment
- `toggle-auto-renew` - Enable/disable auto-renewal
- `add-note` - Add notes to subscriptions
- `toggle-contract` - Enable/disable contract (owner only)

**Read-Only Functions:**
- `get-subscription` - Retrieve subscription details
- `get-user-data` - Get user subscription statistics
- `get-subscription-status` - Check subscription status
- `calculate-total-cost` - Calculate monthly, annual, and total costs
- `get-health-score` - Get subscription health score (0-100)
- `get-active-subscriptions-count` - Count active subscriptions
- `get-trial-subscriptions-count` - Count trial subscriptions
- `check-trial-ending` - Check if trial is ending soon
- `get-reminder` - Get reminder details
- `get-contract-stats` - Global contract statistics

### Technical Details

**Data Structures:**
- Maps for efficient user-specific data storage
- Separate tracking for purchases, subscriptions, alerts, and reminders
- Block height-based timestamps for immutable audit trails
- Configurable thresholds and limits as constants

**Error Handling:**
- Comprehensive error codes for different failure scenarios
- Input validation on all public functions
- Status validation for subscription state transitions

**Security:**
- Owner-only administrative functions
- Per-user data isolation using principal as key
- No cross-contract calls (reduces attack surface)
- Input length validation on string parameters

### Testing

Both contracts pass `clarinet check` with:
- ✔ 2 contracts checked
- No syntax errors
- Clean Clarity code structure
- Proper data type usage throughout

### Use Cases

**Impulse Buy Precrime:**
- Personal finance tracking
- Spending pattern awareness
- Budget accountability
- Financial education through pattern detection

**Subscription Amnesia Auditor:**
- Trial subscription management
- Cost accumulation tracking
- Forgotten subscription prevention
- Monthly budget planning

### Impact

These contracts provide users with transparent, immutable on-chain records of their financial behavior, enabling better decision-making and awareness around spending habits. The decentralized nature ensures data sovereignty while providing powerful analytics capabilities.

### Future Enhancements

Potential improvements for future iterations:
- Integration with notification systems for trial expiration alerts
- Advanced analytics and reporting functions
- Multi-currency support
- Spending category classification
- Social accountability features
- Export functionality for tax/accounting purposes
