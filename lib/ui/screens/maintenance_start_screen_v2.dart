import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/maintenance_models.dart';
import '../../services/database_service.dart';

class MaintenanceStartScreen extends StatefulWidget {
  const MaintenanceStartScreen({super.key, this.initialMaintenanceType});

  final String? initialMaintenanceType;

  @override
  State<MaintenanceStartScreen> createState() => _MaintenanceStartScreenState();
}

class _MaintenanceStartScreenState extends State<MaintenanceStartScreen> {
  late final TextEditingController _technicianController;
  late final TextEditingController _assetController;
  late final TextEditingController _notesController;
  late final DatabaseService _db;

  late int _maintenanceTypeIndex;
  String? _selectedProcedureId;
  String _priority = 'High';
  String _serviceWindow = 'Monthly';
  String _incidentType = 'Unexpected damage';
  bool _isSubmitting = false;
  List<MaintenanceLog> _activeAssignments = const [];

  final Map<int, MaintenanceTypeConfig> _types = {
    0: MaintenanceTypeConfig(
      label: 'AOG Urgent',
      color: const Color(0xFFFF4444),
      icon: Icons.emergency_outlined,
      summary: 'Frequent maintenance and high priority maintenance handling.',
      description:
          'Use this flow for urgent vehicles that need immediate recovery, repeated maintenance attention, or return-to-service work.',
      responseTarget: 'Immediate response',
      checklist: [
        'Ground and tag the unit for urgent maintenance',
        'Inspect critical systems affected by repeated faults',
        'Assign escalation owner and urgent tooling',
        'Complete return-to-service verification',
      ],
      procedures: [
        ProcedureBlueprint(
          id: 'aog_emergency_landing_checks',
          name: 'Emergency Landing Checks',
          description: 'Urgent post-landing review for vehicles returning with high-priority or repeated faults.',
          estimatedTime: '45-70 minutes',
          assetType: 'Priority vehicle',
          priorityTag: 'Priority 1',
          steps: [
            'Review the urgent landing discrepancy and service history',
            'Inspect braking, steering, suspension, and structural checkpoints',
            'Check for repeated fault signatures or abnormal wear',
            'Carry out urgent corrective action on affected assemblies',
            'Run readiness verification before release',
          ],
        ),
        ProcedureBlueprint(
          id: 'aog_critical_system_inspection',
          name: 'Critical System Inspection',
          description: 'Urgent inspection for mission-critical system failures and frequent maintenance events.',
          estimatedTime: '60-90 minutes',
          assetType: 'High priority vehicle',
          priorityTag: 'Priority 1',
          steps: [
            'Secure vehicle and declare operational hold',
            'Inspect the failed critical system and connectors',
            'Perform corrective maintenance using urgent instructions',
            'Validate system performance under load',
            'Document release decision and escalation outcome',
          ],
        ),
        ProcedureBlueprint(
          id: 'aog_hydraulic_pressure_test',
          name: 'Hydraulic Pressure Test',
          description: 'Urgent pressure integrity verification for hydraulics after repeated or high-priority findings.',
          estimatedTime: '40-65 minutes',
          assetType: 'Priority vehicle',
          priorityTag: 'Priority 1',
          steps: [
            'Stabilize the vehicle and isolate the hydraulic circuit',
            'Inspect hoses, lines, and seals for frequent-fault indicators',
            'Run pressure checks across the affected hydraulic zones',
            'Repair or replace leaking or unstable components',
            'Validate restored pressure performance before release',
          ],
        ),
        ProcedureBlueprint(
          id: 'aog_brake_system_emergency_check',
          name: 'Brake System Emergency Check',
          description: 'Urgent brake system assessment for immediate return-to-service decisions.',
          estimatedTime: '50-75 minutes',
          assetType: 'Priority vehicle',
          priorityTag: 'Priority 1',
          steps: [
            'Ground the vehicle and verify brake system safe state',
            'Inspect discs, pads, lines, and fluid condition',
            'Measure wear and identify any repeated braking defect',
            'Carry out emergency corrective maintenance as required',
            'Test braking performance and release suitability',
          ],
        ),
        ProcedureBlueprint(
          id: 'aog_fuel_system_verification',
          name: 'Fuel System Verification',
          description: 'High-priority fuel system verification for frequent maintenance or dispatch-impacting faults.',
          estimatedTime: '45-70 minutes',
          assetType: 'Priority vehicle',
          priorityTag: 'Priority 1',
          steps: [
            'Secure the unit and isolate the fuel supply path',
            'Inspect tanks, lines, pumps, and connectors',
            'Check for leakage, contamination, or unstable fuel delivery',
            'Repair or replace defective fuel components',
            'Verify stable fuel system operation before return to service',
          ],
        ),
      ],
    ),
    1: MaintenanceTypeConfig(
      label: 'Scheduled',
      color: const Color(0xFF00D4FF),
      icon: Icons.calendar_today_outlined,
      summary: 'Monthly services and regular maintenance checklist execution.',
      description:
          'Use this flow for planned services such as monthly inspections, recurring checklist work, and preventive maintenance.',
      responseTarget: 'Planned service window',
      checklist: [
        'Verify due date, service interval, and checklist version',
        'Inspect fluids, fasteners, wear points, and safety items',
        'Record preventive replacements and lubrication tasks',
        'Set the next scheduled maintenance date',
      ],
      procedures: [
        ProcedureBlueprint(
          id: 'scheduled_engine_oil_change',
          name: 'Engine Oil Change',
          description: 'Scheduled oil service as part of regular preventive maintenance.',
          estimatedTime: '60-90 minutes',
          assetType: 'Fleet vehicle',
          priorityTag: 'Planned',
          steps: [
            'Review the maintenance interval and oil service history',
            'Drain and replace engine oil using the approved checklist',
            'Inspect filters, seals, and surrounding leaks',
            'Refill with approved oil and verify levels',
            'Record service completion and next due interval',
          ],
        ),
        ProcedureBlueprint(
          id: 'scheduled_brake_system_inspection',
          name: 'Brake System Inspection',
          description: 'Planned recurring brake inspection for regular service intervals.',
          estimatedTime: '40-60 minutes',
          assetType: 'Fleet vehicle',
          priorityTag: 'Planned',
          steps: [
            'Inspect brake assemblies and fluid condition using the checklist',
            'Measure wear items and evaluate serviceability',
            'Check brake response and safety indicators',
            'Record preventive actions and needed follow-up work',
            'Close the scheduled brake service record',
          ],
        ),
        ProcedureBlueprint(
          id: 'scheduled_landing_gear_maintenance',
          name: 'Landing Gear Maintenance',
          description: 'Scheduled landing gear inspection and servicing for routine maintenance windows.',
          estimatedTime: '55-80 minutes',
          assetType: 'Fleet vehicle',
          priorityTag: 'Planned',
          steps: [
            'Open the landing gear maintenance checklist for the service interval',
            'Inspect struts, joints, supports, and related hardware',
            'Lubricate required points and check fastener condition',
            'Measure visible wear and identify preventive replacements',
            'Document completed landing gear maintenance tasks',
          ],
        ),
        ProcedureBlueprint(
          id: 'scheduled_hydraulic_system_check',
          name: 'Hydraulic System Check',
          description: 'Regular hydraulic inspection and health verification for scheduled service.',
          estimatedTime: '45-70 minutes',
          assetType: 'Fleet vehicle',
          priorityTag: 'Planned',
          steps: [
            'Review hydraulic service interval and prior defects',
            'Inspect fluid levels, lines, and visible leaks',
            'Test hydraulic response and pressure stability',
            'Tighten, service, or replace preventive items where needed',
            'Record checklist completion and next inspection due date',
          ],
        ),
        ProcedureBlueprint(
          id: 'scheduled_fuel_system_inspection',
          name: 'Fuel System Inspection',
          description: 'Routine fuel system inspection as part of monthly or periodic scheduled maintenance.',
          estimatedTime: '45-65 minutes',
          assetType: 'Fleet vehicle',
          priorityTag: 'Planned',
          steps: [
            'Inspect tanks, lines, and fittings against the scheduled checklist',
            'Check for contamination, leakage, or connection issues',
            'Verify pump operation and delivery stability',
            'Carry out preventive service actions where required',
            'Close the fuel system service round and log findings',
          ],
        ),
      ],
    ),
    2: MaintenanceTypeConfig(
      label: 'Unscheduled',
      color: const Color(0xFFFFAA00),
      icon: Icons.report_problem_outlined,
      summary: 'Sudden accident or unexpected damage maintenance handling.',
      description:
          'Use this flow for unexpected damage, sudden accidents, field failures, or any corrective maintenance that was not planned.',
      responseTarget: 'Immediate assessment required',
      checklist: [
        'Secure the scene and isolate the damaged system',
        'Capture visible damage and safety impact',
        'Complete assessment before repair begins',
        'Document emergency corrective actions and follow-up needs',
      ],
      procedures: [
        ProcedureBlueprint(
          id: 'unscheduled_damage_assessment',
          name: 'Damage Assessment',
          description: 'Rapid assessment for sudden damage or unexpected maintenance events.',
          estimatedTime: '45-70 minutes',
          assetType: 'Affected vehicle',
          priorityTag: 'Reactive',
          steps: [
            'Secure the affected area and prevent operation',
            'Inspect damaged parts and nearby systems',
            'Classify severity and service impact',
            'Carry out immediate safeing or temporary repair',
            'Escalate follow-up maintenance or release decision',
          ],
        ),
        ProcedureBlueprint(
          id: 'unscheduled_structural_inspection',
          name: 'Structural Inspection',
          description: 'Unexpected structural review after accident, impact, or sudden visible damage.',
          estimatedTime: '75-120 minutes',
          assetType: 'Affected vehicle',
          priorityTag: 'Reactive',
          steps: [
            'Confirm personnel safety and isolate the vehicle',
            'Inspect structure and safety-critical assemblies',
            'Replace or lock out damaged parts immediately',
            'Perform post-repair operational safety checks',
            'Record incident repair scope and disposition',
          ],
        ),
        ProcedureBlueprint(
          id: 'unscheduled_component_damage_report',
          name: 'Component Damage Report',
          description: 'Reactive documentation and repair planning for a damaged component discovered unexpectedly.',
          estimatedTime: '35-55 minutes',
          assetType: 'Affected vehicle',
          priorityTag: 'Reactive',
          steps: [
            'Identify the damaged component and isolate the affected system',
            'Record visual findings, failure symptoms, and severity',
            'Capture repair impact and replacement requirement',
            'Prepare corrective maintenance recommendations',
            'Submit the damage report into maintenance records',
          ],
        ),
        ProcedureBlueprint(
          id: 'unscheduled_functional_testing',
          name: 'Functional Testing',
          description: 'Unexpected corrective testing after sudden faults, damage, or emergency repairs.',
          estimatedTime: '40-60 minutes',
          assetType: 'Affected vehicle',
          priorityTag: 'Reactive',
          steps: [
            'Confirm the system is safe for controlled testing',
            'Run functional checks on the repaired or damaged subsystem',
            'Observe abnormal behavior, alarms, or instability',
            'Validate whether the unexpected issue has been resolved',
            'Record test outcome and next maintenance action',
          ],
        ),
        ProcedureBlueprint(
          id: 'unscheduled_emergency_repair_procedures',
          name: 'Emergency Repair Procedures',
          description: 'Immediate emergency corrective workflow for sudden accidents or unexpected breakdowns.',
          estimatedTime: '60-95 minutes',
          assetType: 'Affected vehicle',
          priorityTag: 'Reactive',
          steps: [
            'Secure the vehicle and establish emergency maintenance control',
            'Identify the failed or damaged area requiring immediate repair',
            'Carry out emergency corrective actions using approved methods',
            'Check surrounding systems for collateral damage',
            'Verify safe condition and record emergency repair completion',
          ],
        ),
      ],
    ),
  };

  @override
  void initState() {
    super.initState();
    _technicianController = TextEditingController();
    _assetController = TextEditingController();
    _notesController = TextEditingController();
    _db = context.read<DatabaseService>();
    _maintenanceTypeIndex = _typeIndexFromString(widget.initialMaintenanceType) ?? 1;
    _technicianController.addListener(_onTechnicianChanged);
    _loadActiveAssignments();
  }

  @override
  void didUpdateWidget(covariant MaintenanceStartScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialMaintenanceType != widget.initialMaintenanceType) {
      final nextIndex = _typeIndexFromString(widget.initialMaintenanceType);
      if (nextIndex != null) {
        setState(() {
          _maintenanceTypeIndex = nextIndex;
          _selectedProcedureId = null;
        });
      }
    }
  }

  MaintenanceTypeConfig get _currentType => _types[_maintenanceTypeIndex]!;

  MaintenanceLog? get _currentTechnicianAssignment {
    final typedTechnician = _technicianController.text.trim().toLowerCase();
    if (typedTechnician.isEmpty) return null;

    for (final log in _activeAssignments) {
      if (log.technician.trim().toLowerCase() == typedTechnician) {
        return log;
      }
    }
    return null;
  }

  bool get _hasTechnicianConflict => _currentTechnicianAssignment != null;

  Future<void> _loadActiveAssignments() async {
    final activeLogs = await _db.getActiveLogs();
    if (!mounted) return;
    setState(() {
      _activeAssignments = activeLogs;
    });
  }

  void _onTechnicianChanged() {
    if (!mounted) return;
    setState(() {});
  }

  ProcedureBlueprint? get _selectedProcedure {
    for (final procedure in _currentType.procedures) {
      if (procedure.id == _selectedProcedureId) return procedure;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF0A1929),
        appBar: AppBar(title: const Text('Start Maintenance')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(13.w),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _statusCard(),
              SizedBox(height: 14.h),
              _banner(),
              SizedBox(height: 14.h),
              _typeSelector(),
              SizedBox(height: 14.h),
              _logicCard(),
              SizedBox(height: 14.h),
              _assignmentOverviewCard(),
              SizedBox(height: 14.h),
              _inputs(),
              SizedBox(height: 12.h),
              if (_hasTechnicianConflict) ...[
                _technicianConflictCard(_currentTechnicianAssignment!),
                SizedBox(height: 12.h),
              ],
              _procedureDropdown(),
              if (_selectedProcedure != null) ...[
                SizedBox(height: 14.h),
                _detailsCard(_selectedProcedure!),
              ],
              SizedBox(height: 14.h),
              SizedBox(
                width: double.infinity,
                height: 42.h,
                child: ElevatedButton.icon(
                  onPressed: (_isSubmitting || _hasTechnicianConflict)
                      ? null
                      : _startMaintenance,
                  icon: _isSubmitting
                      ? SizedBox(
                          width: 14.w,
                          height: 14.h,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Icon(Icons.play_arrow, size: 14),
                  label: Text(
                    _isSubmitting ? 'Creating Work Order...' : 'Start Maintenance',
                    style: TextStyle(fontSize: 10.sp),
                  ),
                ),
              ),
            ]),
          ),
        ),
      );

  Widget _statusCard() => Container(
        padding: EdgeInsets.all(11.w),
        decoration: BoxDecoration(
          color: const Color(0xFF0F2233),
          border: Border.all(color: AppTheme.successColor.withOpacity(0.35)),
          borderRadius: BorderRadius.circular(14.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.18),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(Icons.check_circle, color: AppTheme.successColor, size: 16.sp),
            SizedBox(width: 8.w),
            Expanded(
              child: Text(
                'All systems ready for maintenance planning',
                style: TextStyle(
                  color: AppTheme.successColor,
                  fontSize: 10.3.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _banner() => Container(
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              _currentType.color.withOpacity(0.14),
              const Color(0xFF10263A),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: _currentType.color.withOpacity(0.35), width: 1.2),
          borderRadius: BorderRadius.circular(14.r),
        ),
        child: Row(
          children: [
            Icon(_currentType.icon, color: _currentType.color, size: 18.sp),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _currentType.label,
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w700,
                      color: _currentType.color,
                    ),
                  ),
                  SizedBox(height: 3.h),
                  Text(
                    _currentType.description,
                    style: TextStyle(
                      fontSize: 9.4.sp,
                      color: const Color(0xFFD8E3EC),
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _typeSelector() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Maintenance Type',
            style: TextStyle(
              fontSize: 11.sp,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 8.h),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6.r),
              border: Border.all(color: const Color(0xFF244761), width: 1),
              color: const Color(0xFF10263A),
            ),
            child: Row(
              children: List.generate(3, (index) {
                final type = _types[index]!;
                return Expanded(
                  child: InkWell(
                    onTap: () => setState(() {
                      _maintenanceTypeIndex = index;
                      _selectedProcedureId = null;
                    }),
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 8.w),
                      decoration: BoxDecoration(
                        color: _maintenanceTypeIndex == index
                            ? type.color.withOpacity(0.1)
                            : const Color(0xFF10263A),
                        border: Border(
                          bottom: BorderSide(
                            color: _maintenanceTypeIndex == index
                                ? type.color
                                : const Color(0xFF244761),
                            width: 2,
                          ),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(type.icon, size: 18.sp, color: _maintenanceTypeIndex == index ? type.color : const Color(0xFF8FA3B8)),
                          SizedBox(height: 4.h),
                          Text(
                            type.label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 9.sp,
                              fontWeight: FontWeight.w700,
                              color: _maintenanceTypeIndex == index ? type.color : const Color(0xFFD8E3EC),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      );

  Widget _logicCard() => Container(
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: const Color(0xFF10263A),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: _currentType.color.withOpacity(0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Operational Logic',
              style: TextStyle(
                fontSize: 10.sp,
                fontWeight: FontWeight.w700,
                color: _currentType.color,
              ),
            ),
            SizedBox(height: 8.h),
            _metaRow('Focus', _currentType.summary),
            _metaRow('Response', _currentType.responseTarget),
            SizedBox(height: 8.h),
            ..._currentType.checklist.map(
              (item) => Padding(
                padding: EdgeInsets.only(bottom: 6.h),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check_circle_outline, size: 14.sp, color: _currentType.color),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        item,
                        style: TextStyle(fontSize: 9.7.sp, color: const Color(0xFFD8E3EC), height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );

  Widget _assignmentOverviewCard() {
    final activeCount = _activeAssignments.length;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: const Color(0xFF10263A),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: const Color(0xFF244761)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.groups_2_outlined, size: 18.sp, color: const Color(0xFF7FDBFF)),
              SizedBox(width: 8.w),
              Text(
                'Technician Assignment Board',
                style: TextStyle(
                  fontSize: 10.6.sp,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              Text(
                '$activeCount active',
                style: TextStyle(
                  fontSize: 9.3.sp,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF7FDBFF),
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            activeCount == 0
                ? 'No technicians are currently locked to an in-progress service.'
                : 'A technician cannot be assigned to another service until their current work order is completed.',
            style: TextStyle(
              fontSize: 9.3.sp,
              height: 1.45,
              color: const Color(0xFFB8C9D8),
            ),
          ),
          if (activeCount > 0) ...[
            SizedBox(height: 10.h),
            ..._activeAssignments.take(3).map(
              (log) => Padding(
                padding: EdgeInsets.only(bottom: 6.h),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B1B29),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${log.technician} on ${log.procedureId}',
                          style: TextStyle(
                            fontSize: 9.2.sp,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Text(
                        _extractAssetId(log.notes),
                        style: TextStyle(
                          fontSize: 8.8.sp,
                          color: const Color(0xFF7FDBFF),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _technicianConflictCard(MaintenanceLog assignment) => Container(
        width: double.infinity,
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: const Color(0xFF341515),
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: const Color(0x66FF6B6B)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.lock_clock_outlined,
              size: 18.sp,
              color: const Color(0xFFFF8A80),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                '${assignment.technician} is already assigned to ${assignment.procedureId} on ${_extractAssetId(assignment.notes)}. Complete that service before creating another one.',
                style: TextStyle(
                  fontSize: 9.5.sp,
                  height: 1.45,
                  color: const Color(0xFFFFD5D2),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _inputs() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Technician Name', const Color(0xFF1976D2)),
          SizedBox(height: 5.h),
          TextField(
            controller: _technicianController,
            decoration: _inputDecoration('Enter technician name', Icons.person, const Color(0xFF1976D2)),
          ),
          SizedBox(height: 12.h),
          _label('Vehicle / Asset ID', _currentType.color),
          SizedBox(height: 5.h),
          TextField(
            controller: _assetController,
            decoration: _inputDecoration('Enter asset or vehicle ID', Icons.precision_manufacturing, _currentType.color),
          ),
          SizedBox(height: 12.h),
          _typeSpecificInput(),
          SizedBox(height: 12.h),
          _label('Maintenance Notes', AppTheme.accentColor),
          SizedBox(height: 5.h),
          TextField(
            controller: _notesController,
            maxLines: 3,
            decoration: _inputDecoration(_notesHint(), Icons.description_outlined, AppTheme.accentColor),
          ),
        ],
      );

  Widget _typeSpecificInput() {
    if (_maintenanceTypeIndex == 0) {
      return _dropdown(
        label: 'Escalation Priority',
        value: _priority,
        items: const ['High', 'Critical', 'Grounded'],
        color: _currentType.color,
        icon: Icons.priority_high,
        onChanged: (value) => setState(() => _priority = value!),
      );
    }
    if (_maintenanceTypeIndex == 1) {
      return _dropdown(
        label: 'Service Window',
        value: _serviceWindow,
        items: const ['Monthly', 'Quarterly', '100 Hours', 'Annual'],
        color: _currentType.color,
        icon: Icons.schedule,
        onChanged: (value) => setState(() => _serviceWindow = value!),
      );
    }
    return _dropdown(
      label: 'Incident Type',
      value: _incidentType,
      items: const ['Unexpected damage', 'Sudden accident', 'Operational failure', 'Field breakdown'],
      color: _currentType.color,
      icon: Icons.report_problem_outlined,
      onChanged: (value) => setState(() => _incidentType = value!),
    );
  }

  Widget _dropdown({
    required String label,
    required String value,
    required List<String> items,
    required Color color,
    required IconData icon,
    required ValueChanged<String?> onChanged,
  }) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(label, color),
          SizedBox(height: 5.h),
          DropdownButtonFormField<String>(
            initialValue: value,
            items: items.map((item) => DropdownMenuItem<String>(value: item, child: Text(item))).toList(),
            onChanged: onChanged,
            decoration: _inputDecoration(label, icon, color),
          ),
        ],
      );

  Widget _procedureDropdown() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select Procedure (${_currentType.label})',
            style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w700, color: _currentType.color),
          ),
          SizedBox(height: 5.h),
          DropdownButtonFormField<String>(
            initialValue: _selectedProcedureId,
            hint: const Text('Choose procedure...'),
            items: _currentType.procedures
                .map((proc) => DropdownMenuItem<String>(value: proc.id, child: Text(proc.name)))
                .toList(),
            onChanged: (value) => setState(() => _selectedProcedureId = value),
            decoration: _inputDecoration('Choose procedure...', Icons.build, const Color(0xFF388E3C)),
          ),
        ],
      );

  Widget _detailsCard(ProcedureBlueprint procedure) => Container(
        padding: EdgeInsets.all(11.w),
        decoration: BoxDecoration(
          color: const Color(0xFF10263A),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: AppTheme.accentColor.withOpacity(0.15)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            'Procedure Details',
            style: TextStyle(fontSize: 10.sp, fontWeight: FontWeight.w700, color: AppTheme.accentColor),
          ),
          SizedBox(height: 6.h),
          _metaRow('Procedure', procedure.name),
          _metaRow('Asset Type', procedure.assetType),
          _metaRow('Maintenance Type', _currentType.label),
          _metaRow('Priority', procedure.priorityTag),
          _metaRow('Estimated Time', procedure.estimatedTime),
          SizedBox(height: 8.h),
          Text(procedure.description, style: TextStyle(fontSize: 9.7.sp, color: const Color(0xFFB8C9D8), height: 1.45)),
          SizedBox(height: 8.h),
          ...procedure.steps.asMap().entries.map(
                (entry) => Padding(
                  padding: EdgeInsets.only(bottom: 5.h),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${entry.key + 1}. ', style: TextStyle(fontSize: 9.5.sp, fontWeight: FontWeight.w700, color: AppTheme.primaryColor)),
                      Expanded(child: Text(entry.value, style: TextStyle(fontSize: 9.5.sp, color: const Color(0xFFE6EEF5), height: 1.4))),
                    ],
                  ),
                ),
              ),
        ]),
      );

  Widget _metaRow(String label, String value) => Padding(
        padding: EdgeInsets.only(bottom: 5.h),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 95.w,
              child: Text(label, style: TextStyle(fontSize: 9.5.sp, color: const Color(0xFF8FA3B8))),
            ),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 9.5.sp, fontWeight: FontWeight.w700, color: const Color(0xFF7FDBFF)),
              ),
            ),
          ],
        ),
      );

  Widget _label(String text, Color color) => Text(
        text,
        style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w700, color: color),
      );

  InputDecoration _inputDecoration(String hint, IconData icon, Color color) => InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: const Color(0xFF7B92A8), fontSize: 10.sp),
        prefixIcon: Icon(icon, size: 16.sp, color: color),
        filled: true,
        fillColor: const Color(0xFF10263A),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: const BorderSide(color: Color(0xFF244761)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: BorderSide(color: color, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: BorderSide(color: color, width: 2),
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
        isDense: true,
      );

  String _notesHint() {
    if (_maintenanceTypeIndex == 0) {
      return 'Describe repeated faults, dispatch impact, or urgent readiness concerns';
    }
    if (_maintenanceTypeIndex == 1) {
      return 'Add monthly checklist notes, due items, or preventive service remarks';
    }
    return 'Describe the sudden accident, unexpected damage, or repair requirement';
  }

  Future<void> _startMaintenance() async {
    final procedure = _selectedProcedure;
    final technician = _technicianController.text.trim();
    final assetId = _assetController.text.trim();

    if (technician.isEmpty || assetId.isEmpty || procedure == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter technician name, asset ID, and select a procedure.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final activeAssignment =
          await _db.getActiveLogForTechnician(technician);
      if (activeAssignment != null) {
        throw StateError(
          '$technician is already assigned to ${activeAssignment.procedureId} (${_extractAssetId(activeAssignment.notes)}). Complete that service before assigning another one.',
        );
      }

      final existingLogs = await _db.getLogs();
      final isDuplicate = existingLogs.any((log) {
        final sameTechnician =
            log.technician.trim().toLowerCase() == technician.toLowerCase();
        final sameProcedure =
            log.procedureId.trim().toLowerCase() == procedure.name.toLowerCase();
        final sameAsset =
            _extractAssetId(log.notes).toLowerCase() == assetId.toLowerCase();
        final sameStatus = log.status.toLowerCase() == 'in-progress';
        return sameTechnician && sameProcedure && sameAsset && sameStatus;
      });

      if (isDuplicate) {
        throw StateError(
          'A matching in-progress work order already exists for $technician on asset $assetId.',
        );
      }

      final savedProcedure = MaintenanceProcedure(
        name: procedure.name,
        description: '${procedure.description}\n${_contextSummary()}\nAsset ID: $assetId',
        aircraftType: procedure.assetType,
        technician: technician,
        status: 'in-progress',
        steps: procedure.steps
            .asMap()
            .entries
            .map(
              (entry) => MaintenanceStep(
                stepNumber: entry.key + 1,
                instruction: entry.value,
                component: procedure.name,
                requiresVerification: entry.key == procedure.steps.length - 1,
                toolsRequired: _toolingSummary(),
                safetyWarning: _currentType.summary,
                expectedResult: 'Step ${entry.key + 1} completed successfully',
              ),
            )
            .toList(),
      );

      final log = MaintenanceLog(
        procedureId: procedure.name,
        technician: technician,
        status: 'in-progress',
        notes: 'Asset ID: $assetId\n${_contextSummary()}\nNotes: ${_notesController.text.trim()}',
      );

      await _db.saveProcedure(savedProcedure);
      await _db.saveLog(log);
      await _db.saveHistoryEntry('$technician started ${procedure.name} for $assetId', 'procedure');
      await _loadActiveAssignments();

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('${_currentType.label} Work Order Created'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Technician: $technician'),
              Text('Asset ID: $assetId'),
              Text('Procedure: ${procedure.name}'),
              Text('Response Target: ${_currentType.responseTarget}'),
              Text('Estimated Time: ${procedure.estimatedTime}'),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
          ],
        ),
      );
      _technicianController.clear();
      _assetController.clear();
      _notesController.clear();
      setState(() {
        _selectedProcedureId = null;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to start maintenance: $e'), backgroundColor: AppTheme.errorColor),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  String _contextSummary() {
    if (_maintenanceTypeIndex == 0) return 'Escalation Priority: $_priority';
    if (_maintenanceTypeIndex == 1) return 'Service Window: $_serviceWindow';
    return 'Incident Type: $_incidentType';
  }

  String _toolingSummary() {
    if (_maintenanceTypeIndex == 0) return 'Urgent tooling and release verification kit';
    if (_maintenanceTypeIndex == 1) return 'Scheduled checklist and preventive service tools';
    return 'Damage assessment kit and corrective maintenance tools';
  }

  String _extractAssetId(String? notes) {
    if (notes == null || notes.isEmpty) return 'Unknown asset';
    final match = RegExp(r'Asset ID:\s*([^\n\r]+)', caseSensitive: false)
        .firstMatch(notes);
    return match?.group(1)?.trim() ?? 'Unknown asset';
  }

  int? _typeIndexFromString(String? type) {
    switch (type) {
      case 'aog':
        return 0;
      case 'scheduled':
        return 1;
      case 'unscheduled':
        return 2;
      default:
        return null;
    }
  }

  @override
  void dispose() {
    _technicianController.removeListener(_onTechnicianChanged);
    _technicianController.dispose();
    _assetController.dispose();
    _notesController.dispose();
    super.dispose();
  }
}

class MaintenanceTypeConfig {
  const MaintenanceTypeConfig({
    required this.label,
    required this.color,
    required this.icon,
    required this.summary,
    required this.description,
    required this.responseTarget,
    required this.checklist,
    required this.procedures,
  });

  final String label;
  final Color color;
  final IconData icon;
  final String summary;
  final String description;
  final String responseTarget;
  final List<String> checklist;
  final List<ProcedureBlueprint> procedures;
}

class ProcedureBlueprint {
  const ProcedureBlueprint({
    required this.id,
    required this.name,
    required this.description,
    required this.estimatedTime,
    required this.assetType,
    required this.priorityTag,
    required this.steps,
  });

  final String id;
  final String name;
  final String description;
  final String estimatedTime;
  final String assetType;
  final String priorityTag;
  final List<String> steps;
}
