# Pharmacy Prescription Drug Take-Back Event Coordination

A blockchain-based community health platform for organizing pharmaceutical collection events, coordinating volunteers, and ensuring proper medication disposal.

## Overview

This smart contract system enables secure and transparent management of drug take-back events, helping communities safely dispose of unused or expired prescription medications while maintaining detailed records of collection activities.

## Features

### Event Management
- Create and schedule drug collection events
- Set location details and capacity limits
- Track event status (planned, active, completed, cancelled)
- Record collected medication quantities

### Volunteer Coordination
- Register and manage volunteer coordinators
- Track volunteer participation and hours
- Assign volunteers to specific events
- Monitor volunteer performance metrics

### Collection Tracking
- Document collected medication quantities by event
- Track disposal methods and facility information
- Generate collection reports and statistics
- Maintain chain of custody records

### Public Awareness
- Publish event information for community access
- Track promotional campaign effectiveness
- Record public education metrics
- Monitor participation rates

## Smart Contract: drug-take-back-event-coordinator

The core contract manages all aspects of drug take-back event coordination, including:

- Event creation and lifecycle management
- Volunteer registration and assignment
- Collection quantity tracking
- Safe disposal documentation
- Reporting and analytics

## Getting Started

### Prerequisites
- Clarinet installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone https://github.com/sofiabby223/Pharmacy-prescription-drug-take-back-event-coordination.git

# Navigate to project directory
cd Pharmacy-prescription-drug-take-back-event-coordination

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Open Clarinet console
clarinet console
```

## Contract Functions

### Public Functions
- `create-event` - Schedule a new collection event
- `register-volunteer` - Add volunteer to system
- `assign-volunteer` - Assign volunteer to event
- `record-collection` - Log collected quantities
- `complete-event` - Finalize event with disposal documentation
- `cancel-event` - Cancel scheduled event

### Read-Only Functions
- `get-event-details` - Retrieve event information
- `get-volunteer-info` - Get volunteer details
- `get-event-collections` - View collection statistics
- `get-total-collections` - System-wide collection totals

## Data Structures

### Event
- Event ID
- Location and date
- Coordinator information
- Collection quantities
- Status and completion data

### Volunteer
- Volunteer ID
- Contact information
- Training status
- Event assignments
- Participation hours

### Collection Record
- Event reference
- Quantity collected
- Medication types (categorized)
- Disposal facility
- Timestamp

## Safety and Compliance

This system supports compliance with:
- DEA medication disposal regulations
- Environmental protection standards
- Community health initiatives
- Proper pharmaceutical waste handling

## Contributing

Contributions are welcome! Please read our contributing guidelines before submitting pull requests.

## License

MIT License - see LICENSE file for details

## Contact

For questions or support, please open an issue on GitHub.

## Acknowledgments

Built with Clarinet and Clarity for secure, transparent pharmaceutical disposal coordination.
