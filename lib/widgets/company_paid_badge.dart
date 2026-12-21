import 'package:flutter/material.dart';
import 'package:fuodz/utils/shared_fare_collect.dart';
import 'package:localize_and_translate/localize_and_translate.dart';

/// Shown on every driver screen of a Corporate trip paid by the passenger's
/// company: the driver must not collect any money from the passenger.
class CompanyPaidBadge extends StatelessWidget {
  const CompanyPaidBadge({Key? key, this.compact = false}) : super(key: key);

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey("company-paid-badge"),
      width: double.infinity,
      margin: EdgeInsets.symmetric(vertical: compact ? 4 : 8),
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: compact ? 6 : 10),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        border: Border.all(color: Colors.green.shade700),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(Icons.business_center_rounded, color: Colors.green.shade800),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              kCompanyPaidLabel.tr(),
              style: TextStyle(
                color: Colors.green.shade900,
                fontWeight: FontWeight.w700,
                fontSize: compact ? 13 : 15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
