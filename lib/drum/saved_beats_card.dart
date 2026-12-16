import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import 'drum_slots.dart';

/// The saved-beats block of the drum machine.
///
/// The sets belong to whoever is signed in and come from the site rather than
/// this machine. A visitor gets the machine with nothing kept, and the reason
/// is said out loud rather than hidden: the moment to make an account is while
/// a beat you like is on screen.
class SavedBeatsCard extends StatelessWidget {
  final DrumSlots? slots;
  final bool signedIn;
  final TextEditingController name;
  final VoidCallback onSave;
  final ValueChanged<DrumSlot> onLoad;
  final ValueChanged<String> onDelete;
  final VoidCallback onOpenAccount;

  const SavedBeatsCard({
    super.key,
    required this.slots,
    required this.signedIn,
    required this.name,
    required this.onSave,
    required this.onLoad,
    required this.onDelete,
    required this.onOpenAccount,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final slots = this.slots;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                L.t(context, 'Saved beats'),
                style: theme.textTheme.titleSmall,
              ),
            ),
            if (slots != null) Text('${slots.slots.length}/${DrumSlots.max}'),
          ],
        ),
        const SizedBox(height: 8),
        if (!signedIn)
          _makeAccountHint(context)
        else if (slots == null)
          Text(
            L.t(context, 'Reading your saved beats.'),
            style: theme.textTheme.bodySmall,
          )
        else
          _savedSlots(context, slots),
      ],
    );
  }

  Widget _makeAccountHint(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          L.t(
            context,
            'An account keeps up to eight of these sets on the site, so they '
            'are still there from another computer. Without one the grid '
            'starts empty every time the page reloads.',
          ),
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            key: const Key('open-account'),
            onPressed: onOpenAccount,
            icon: const Icon(Icons.person_add_alt),
            label: Text(L.t(context, 'Make an account')),
          ),
        ),
      ],
    );
  }

  Widget _savedSlots(BuildContext context, DrumSlots slots) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SlotField(
          name: name,
          canSave: name.text.trim().isNotEmpty && slots.hasRoom,
          onSubmit: onSave,
        ),
        const SizedBox(height: 8),
        if (slots.slots.isEmpty)
          Text(
            L.t(context, 'Nothing saved yet.'),
            style: theme.textTheme.bodySmall,
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final slot in slots.slots)
                InputChip(
                  key: Key('slot-${slot.name}'),
                  label: Text(_slotLabel(context, slot)),
                  onPressed: () => onLoad(slot),
                  onDeleted: () => onDelete(slot.name),
                ),
            ],
          ),
        const SizedBox(height: 6),
        Text(
          slots.hasRoom
              ? L.t(
                  context,
                  'Saving over a name you already used replaces that set. '
                  'A chip loads its bars back into the grid.',
                )
              : L.t(
                  context,
                  'Eight sets is the most one account keeps. Delete one to '
                  'save another.',
                ),
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  String _slotLabel(BuildContext context, DrumSlot slot) => L.f(
    context,
    slot.bars.length == 1 ? '{name} - {n} bar' : '{name} - {n} bars',
    {'name': slot.name, 'n': '${slot.bars.length}'},
  );
}

/// A name and the button that files the current bars under it.
class SlotField extends StatelessWidget {
  final TextEditingController name;
  final bool canSave;
  final VoidCallback onSubmit;

  const SlotField({
    super.key,
    required this.name,
    required this.canSave,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: TextField(
            key: const Key('slot-name'),
            controller: name,
            maxLength: 20,
            decoration: InputDecoration(
              labelText: L.t(context, 'Name this beat'),
              counterText: '',
              isDense: true,
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (_) => onSubmit(),
          ),
        ),
        const SizedBox(width: 10),
        FilledButton.icon(
          key: const Key('save-slot'),
          onPressed: canSave ? onSubmit : null,
          icon: const Icon(Icons.save_outlined),
          label: Text(L.t(context, 'Save')),
        ),
      ],
    );
  }
}
