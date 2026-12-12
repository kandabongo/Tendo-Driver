import 'package:flutter/material.dart';
import 'package:fuodz/services/validator.service.dart';
import 'package:fuodz/widgets/buttons/custom_button.dart';
import 'package:fuodz/widgets/custom_text_form_field.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:velocity_x/velocity_x.dart';

// Collects a whole-ZMW amount and the mobile-money phone number for a ZynlePay
// top-up. ZynlePay auto-detects the operator (MTN/Airtel/Zamtel) from the number,
// so no operator picker is needed. Amounts are whole kwacha (no decimals).
class ZynlePayTopUpBottomSheet extends StatefulWidget {
  ZynlePayTopUpBottomSheet({
    required this.onSubmit,
    Key? key,
  }) : super(key: key);

  final Function(String amount, String phone) onSubmit;

  @override
  _ZynlePayTopUpBottomSheetState createState() =>
      _ZynlePayTopUpBottomSheetState();
}

class _ZynlePayTopUpBottomSheetState extends State<ZynlePayTopUpBottomSheet> {
  final formKey = GlobalKey<FormState>();
  final amountTEC = TextEditingController();
  final phoneTEC = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: context.mq.viewPadding.bottom),
      child: VStack(
        [
          "Mobile Money Top-Up".tr().text.xl2.semiBold.make(),
          "Enter the amount and the mobile money number to charge"
              .tr()
              .text
              .make(),
          Form(
            key: formKey,
            child: VStack([
              CustomTextFormField(
                labelText: "Amount (ZMW)".tr(),
                textEditingController: amountTEC,
                keyboardType: TextInputType.number,
                validator: (value) => FormValidator.validateEmpty(
                  value,
                  errorTitle: "Amount".tr(),
                ),
              ).py12(),
              CustomTextFormField(
                labelText: "Mobile Money Number".tr(),
                textEditingController: phoneTEC,
                keyboardType: TextInputType.phone,
                validator: (value) => FormValidator.validateEmpty(
                  value,
                  errorTitle: "Mobile Money Number".tr(),
                ),
              ).py12(),
            ]),
          ).py12(),
          CustomButton(
            title: "TOP-UP".tr(),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                widget.onSubmit(amountTEC.text.trim(), phoneTEC.text.trim());
              }
            },
          ),
        ],
      )
          .hOneThird(context)
          .p20()
          .pOnly(bottom: context.mq.viewInsets.bottom)
          .scrollVertical(),
    );
  }
}
