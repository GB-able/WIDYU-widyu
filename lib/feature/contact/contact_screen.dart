import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:widu/core/model/myPage/contact/family_member.dart';
import 'package:widu/core/model/myPage/contact/representative.dart';
import 'package:widu/core/ui/theme/colors.dart';
import 'package:widu/core/ui/theme/typos.dart';
import 'package:widu/core/ui/widget/ui_event_listener.dart';
import 'package:widu/core/ui/widget/widu_icon.dart';
import 'package:widu/core/ui/widget/widyu_divider.dart';
import 'package:widu/core/util/extension/string_extension.dart';
import 'package:widu/core/util/show_toast.dart';
import 'package:widu/feature/contact/contact_ui_event.dart';
import 'package:widu/feature/contact/contact_view_model.dart';
import 'package:widu/gen/assets.gen.dart';

part 'widget/contact_app_bar.dart';
part 'widget/family_contact_content.dart';
part 'widget/family_contact_view.dart';
part 'widget/representative_contact_view.dart';

class ContactScreen extends ConsumerWidget {
  const ContactScreen({super.key});

  void _handleEvent(ContactUiEvent event) {
    switch (event) {
      case FetchContactFailure():
        showToast('연락처 조회에 실패했습니다.');

      case UpdateRepresentativeContactFailure():
        showToast('대표 연락처 변경에 실패했습니다.');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewModel = ref.watch(contactViewModelProvider.notifier);
    final uiState = ref.watch(contactViewModelProvider);

    return UiEventListener(
      stream: viewModel.uiEvent,
      onEvent: _handleEvent,
      child: Scaffold(
        appBar: const _ContactAppBar(),
        body: uiState.isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  const SizedBox(height: 16),
                  _RepresentativeContactView(
                    representative: uiState.representative,
                  ),
                  const SizedBox(height: 40),
                  const WidyuDivider(),
                  const SizedBox(height: 40),
                  _FamilyContactView(
                    familyMembers: uiState.familyMembers,
                    onRepresentativeSelected:
                        viewModel.updateRepresentativeContact,
                  ),
                ],
              ),
      ),
    );
  }
}
