import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/extensions.dart';
import '../../../../services/sip/sip_service.dart';
import '../../../../shared/models/contact.dart';

/// Contacts list provider (local storage)
final contactsProvider = StateProvider<List<Contact>>((ref) => []);

/// Search query provider
final contactSearchProvider = StateProvider<String>((ref) => '');

/// Filtered contacts provider
final filteredContactsProvider = Provider<List<Contact>>((ref) {
  final contacts = ref.watch(contactsProvider);
  final searchQuery = ref.watch(contactSearchProvider).toLowerCase();

  if (searchQuery.isEmpty) {
    return contacts;
  }

  return contacts.where((contact) {
    return contact.name.toLowerCase().contains(searchQuery) ||
        contact.phoneNumbers.any(
          (phone) => phone.number.contains(searchQuery),
        );
  }).toList();
});

/// Contacts screen
class ContactsScreen extends ConsumerWidget {
  const ContactsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contacts = ref.watch(filteredContactsProvider);
    final searchQuery = ref.watch(contactSearchProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Contacts'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              _showSearchDialog(context, ref);
            },
          ),
        ],
      ),
      body: contacts.isEmpty && searchQuery.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.contacts_outlined,
                    size: 64,
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No contacts yet',
                    style: context.textTheme.titleMedium?.copyWith(
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Add contacts to quickly call or message them',
                    style: context.textTheme.bodyMedium?.copyWith(
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () => _showAddContactDialog(context, ref),
                    icon: const Icon(Icons.person_add),
                    label: const Text('Add Contact'),
                  ),
                ],
              ),
            )
          : contacts.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.search_off,
                        size: 64,
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No contacts found for "$searchQuery"',
                        style: context.textTheme.bodyLarge?.copyWith(
                          color: context.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: contacts.length,
                  itemBuilder: (context, index) {
                    final contact = contacts[index];
                    final showHeader = index == 0 ||
                        contact.name[0].toUpperCase() !=
                            contacts[index - 1].name[0].toUpperCase();

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (showHeader)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                            child: Text(
                              contact.name[0].toUpperCase(),
                              style: context.textTheme.titleSmall?.copyWith(
                                color: context.colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        _ContactTile(contact: contact),
                      ],
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddContactDialog(context, ref),
        child: const Icon(Icons.person_add),
      ),
    );
  }

  void _showSearchDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) {
        final controller = TextEditingController(
          text: ref.read(contactSearchProvider),
        );

        return AlertDialog(
          title: const Text('Search Contacts'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Search by name or number',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (value) {
              ref.read(contactSearchProvider.notifier).state = value;
            },
          ),
          actions: [
            TextButton(
              onPressed: () {
                ref.read(contactSearchProvider.notifier).state = '';
                Navigator.pop(context);
              },
              child: const Text('Clear'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ],
        );
      },
    );
  }

  void _showAddContactDialog(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Contact'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Name',
                prefixIcon: Icon(Icons.person),
              ),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: phoneController,
              decoration: const InputDecoration(
                labelText: 'Phone Number',
                prefixIcon: Icon(Icons.phone),
              ),
              keyboardType: TextInputType.phone,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (nameController.text.isNotEmpty &&
                  phoneController.text.isNotEmpty) {
                final contact = Contact(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: nameController.text,
                  phoneNumbers: [PhoneNumber(number: phoneController.text)],
                  createdAt: DateTime.now(),
                );

                final contacts = [...ref.read(contactsProvider), contact];
                contacts.sort((a, b) => a.name.compareTo(b.name));
                ref.read(contactsProvider.notifier).state = contacts;

                Navigator.pop(context);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

/// Contact list tile
class _ContactTile extends ConsumerWidget {
  const _ContactTile({required this.contact});

  final Contact contact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      onTap: () => _showContactDetails(context, ref),
      leading: CircleAvatar(
        backgroundColor: context.colorScheme.primaryContainer,
        child: contact.avatarUrl != null
            ? ClipOval(
                child: Image.network(
                  contact.avatarUrl!,
                  fit: BoxFit.cover,
                ),
              )
            : Text(
                contact.initials,
                style: TextStyle(
                  color: context.colorScheme.onPrimaryContainer,
                ),
              ),
      ),
      title: Text(contact.name),
      subtitle: contact.primaryPhone != null
          ? Text(contact.primaryPhone!.number.formatPhoneNumber())
          : null,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (contact.isFavorite)
            Icon(
              Icons.star,
              color: context.colorScheme.primary,
              size: 20,
            ),
          IconButton(
            icon: const Icon(Icons.call),
            onPressed: () => _initiateCall(ref),
          ),
        ],
      ),
    );
  }

  Future<void> _initiateCall(WidgetRef ref) async {
    final phone = contact.primaryPhone;
    if (phone == null) return;

    final sipService = ref.read(sipServiceProvider);
    if (!sipService.isRegistered) return;

    await sipService.makeCall(phone.number);
  }

  void _showContactDetails(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.colorScheme.onSurfaceVariant.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              CircleAvatar(
                radius: 40,
                backgroundColor: context.colorScheme.primaryContainer,
                child: Text(
                  contact.initials,
                  style: context.textTheme.headlineMedium?.copyWith(
                    color: context.colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                contact.name,
                style: context.textTheme.headlineSmall,
              ),
              if (contact.company != null) ...[
                const SizedBox(height: 4),
                Text(
                  contact.company!,
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 24),

              // Phone numbers
              ...contact.phoneNumbers.map((phone) => ListTile(
                    leading: Icon(_getPhoneLabelIcon(phone.label)),
                    title: Text(phone.number.formatPhoneNumber()),
                    subtitle: Text(phone.label.name.capitalize()),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.call),
                          onPressed: () async {
                            Navigator.pop(context);
                            final sipService = ref.read(sipServiceProvider);
                            await sipService.makeCall(phone.number);
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.message),
                          onPressed: () {
                            Navigator.pop(context);
                            // TODO: Navigate to chat
                          },
                        ),
                      ],
                    ),
                  )),

              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      // TODO: Edit contact
                    },
                    icon: const Icon(Icons.edit),
                    label: const Text('Edit'),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _deleteContact(ref);
                    },
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Delete'),
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getPhoneLabelIcon(PhoneLabel label) {
    switch (label) {
      case PhoneLabel.mobile:
        return Icons.phone_android;
      case PhoneLabel.home:
        return Icons.home;
      case PhoneLabel.work:
        return Icons.business;
      case PhoneLabel.fax:
        return Icons.fax;
      case PhoneLabel.other:
        return Icons.phone;
    }
  }

  void _deleteContact(WidgetRef ref) {
    final contacts = ref.read(contactsProvider);
    ref.read(contactsProvider.notifier).state =
        contacts.where((c) => c.id != contact.id).toList();
  }
}
