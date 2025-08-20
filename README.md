# Oversized and Heavy Haul Transportation System

A comprehensive blockchain-based system for managing oversized and heavy haul transportation operations using Clarity smart contracts on the Stacks blockchain.

## System Overview

This system provides a complete solution for managing the complex logistics of oversized and heavy haul transportation, including permit coordination, route planning, equipment management, safety compliance monitoring, and infrastructure impact assessment.

## Core Features

### 1. Permit Management
- Digital permit application and approval workflow
- Multi-jurisdictional permit coordination
- Automated compliance checking
- Permit status tracking and notifications

### 2. Route Planning & Optimization
- Dynamic route calculation based on load specifications
- Bridge and infrastructure clearance verification
- Traffic pattern analysis and optimal timing
- Alternative route suggestions for contingencies

### 3. Equipment & Escort Coordination
- Specialized equipment inventory management
- Escort vehicle scheduling and coordination
- Driver certification and availability tracking
- Equipment maintenance and safety records

### 4. Real-time Monitoring & Compliance
- GPS tracking and load condition monitoring
- Safety compliance verification
- Automated alerts for violations or issues
- Performance metrics and reporting

### 5. Infrastructure Impact Assessment
- Road condition analysis and impact prediction
- Maintenance cost allocation and tracking
- Infrastructure damage assessment
- Coordination with road authorities

## Smart Contract Architecture

The system consists of five interconnected Clarity smart contracts:

### 1. `permit-manager.clar`
Handles permit applications, approvals, and compliance tracking.

**Key Functions:**
- `apply-for-permit`: Submit new permit applications
- `approve-permit`: Authority approval of permits
- `check-compliance`: Verify permit compliance
- `get-permit-status`: Query permit information

### 2. `route-planner.clar`
Manages route planning, optimization, and clearance verification.

**Key Functions:**
- `plan-route`: Calculate optimal routes
- `verify-clearances`: Check bridge and infrastructure clearances
- `update-route`: Modify routes based on conditions
- `get-route-details`: Retrieve route information

### 3. `equipment-coordinator.clar`
Coordinates specialized equipment and escort vehicles.

**Key Functions:**
- `register-equipment`: Add equipment to inventory
- `schedule-escort`: Coordinate escort vehicles
- `check-availability`: Verify equipment availability
- `update-equipment-status`: Track equipment conditions

### 4. `monitoring-compliance.clar`
Provides real-time monitoring and safety compliance tracking.

**Key Functions:**
- `start-monitoring`: Begin load monitoring
- `update-location`: Track GPS coordinates
- `report-violation`: Log compliance violations
- `get-monitoring-data`: Retrieve tracking information

### 5. `infrastructure-assessment.clar`
Manages infrastructure impact assessment and maintenance coordination.

**Key Functions:**
- `assess-impact`: Evaluate infrastructure impact
- `allocate-costs`: Distribute maintenance costs
- `report-damage`: Document infrastructure damage
- `get-assessment-data`: Retrieve impact assessments

## Data Structures

### Load Specification
```clarity
{
  load-id: uint,
  weight: uint,
  dimensions: {width: uint, height: uint, length: uint},
  cargo-type: (string-ascii 50),
  origin: (string-ascii 100),
  destination: (string-ascii 100),
  operator: principal
}
