import 'dart:io';

import 'package:chatbond/core/constants/app_constants.dart';
import 'package:chatbond/core/widgets/custom_formfield.dart';
import 'package:chatbond/consts.dart';
import 'package:chatbond/features/auth/presentation/providers/auth_provider.dart';
import 'package:chatbond/features/profile/presentation/providers/profile_provider.dart';
import 'package:delightful_toast/delight_toast.dart';
import 'package:delightful_toast/toast/components/toast_card.dart';
import 'package:delightful_toast/toast/utils/enums.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final RegExp _usernameRegex =
      RegExp(r'^(?![._])(?!.*\.\.)[a-z0-9._]+(?<![._])$');
  final GlobalKey<FormState> _registerFormKey = GlobalKey();
  File? selectedImage;
  String? name, username, email, password;

  bool usernameChecked = false;
  bool usernameAvailable = false;
  bool isLoading = false;

  final TextEditingController _usernameController = TextEditingController();

  String? _validateUsername(String? value) {
    final username = value?.trim().toLowerCase() ?? '';

    if (username.isEmpty) {
      return 'Username is required';
    }

    if (username.length < 3 || username.length > 30) {
      return 'Username must be 3–30 characters';
    }

    if (!_usernameRegex.hasMatch(username)) {
      return 'Use lowercase letters, numbers, . and _';
    }

    return null;
  }

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  void _showToast(String text, IconData icon) {
    try {
      DelightToastBar(
        autoDismiss: true,
        position: DelightSnackbarPosition.top,
        builder: (context) {
          return ToastCard(
              color: Colors.grey,
              leading: Icon(icon, size: 20),
              title: Text(
                text,
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
              ));
        },
      ).show(context);
    } catch (e) {
      print(e);
    }
  }

  Future<void> _checkUsernameAvailability() async {
    final username = _usernameController.text.trim().toLowerCase();

    final validationError = _validateUsername(username);

    if (validationError != null) {
      _showToast(validationError, Icons.warning);
      return;
    }

    await ref.read(checkUsernameAvailabilityProvider.notifier).check(username);

    if (!mounted) return;

    final state = ref.read(checkUsernameAvailabilityProvider);

    if (state.hasError) {
      _showToast(
        state.error.toString(),
        Icons.error,
      );
      return;
    }

    final available = state.value ?? false;

    setState(() {
      usernameChecked = true;
      usernameAvailable = available;
    });

    if (available) {
      _showToast(
        'Username is available',
        Icons.check,
      );
    } else {
      _showToast(
        'Username is already taken',
        Icons.close,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final signupState = ref.watch(signupProvider);

    ref.listen(signupProvider, (previous, state) {
      state.when(
          data: (authUser) {
            if (authUser != null) {
              _showToast('Account created. Verify your email to continue.',
                  Icons.check);
              Navigator.of(context).pushNamedAndRemoveUntil(
                AppConstants.verifyOtpRoute,
                (route) => false,
                arguments: {
                  'purpose': 'SIGNUP',
                  'email': email,
                  'pendingImage': selectedImage,
                  'pendingName': name,
                },
              );
            }
          },
          error: (error, _) {
            _showToast(error.toString(), Icons.error);
          },
          loading: () {});

      // state.whenData((authUser) {
      //   if (authUser != null) {
      //     _showToast(
      //         'Account created. Verify your email to continue.', Icons.check);
      //     Navigator.of(context).pushReplacementNamed(
      //       AppConstants.verifyOtpRoute,
      //       arguments: {
      //         'purpose': 'signup',
      //         'email': email,
      //         // no uid exists yet (unverified) — carry these along so the
      //         // profile can be created once verifyOtp() returns a real uid
      //         'pendingImage': selectedImage,
      //         'pendingName': name,
      //       },
      //     );
      //   }
      // });
      // state.whenError((error, _) {
      //   _showToast(error.toString(), Icons.error);
      // });
    });

    bool isProcessing = signupState.isLoading;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: SingleChildScrollView(child: _buildUI(context, isProcessing)),
    );
  }

  Widget _buildUI(BuildContext context, bool isProcessing) {
    return IntrinsicHeight(
      child: SafeArea(
          child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 20),
        child: Column(
          children: [
            _headerText(),
            if (!isProcessing) _registerForm(context),
            const Spacer(flex: 7),
            if (!isProcessing) _loginAccountLink(context),
            if (isProcessing)
              const Expanded(child: Center(child: CircularProgressIndicator()))
          ],
        ),
      )),
    );
  }

  Widget _headerText() {
    return SizedBox(
      width: MediaQuery.sizeOf(context).width,
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Let's get going",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          Text(
            "Register an account using the form below",
            style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.w500, color: Colors.grey),
          )
        ],
      ),
    );
  }

  Widget _registerForm(BuildContext context) {
    return Container(
      height: MediaQuery.sizeOf(context).height * 0.6,
      margin: EdgeInsets.symmetric(
          vertical: MediaQuery.sizeOf(context).height * 0.03),
      child: Form(
          key: _registerFormKey,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _pfpSelectionField(),
              CustomFormfield(
                  hintText: "Name",
                  height: MediaQuery.sizeOf(context).height * 0.1,
                  validateRegEx: NAME_VALIDATION_REGEX,
                  onSaved: (value) {
                    name = value;
                  }),
              CustomFormfield(
                  hintText: "Email",
                  height: MediaQuery.sizeOf(context).height * 0.1,
                  validateRegEx: EMAIL_VALIDATION_REGEX,
                  onSaved: (value) {
                    email = value;
                  }),
              _buildUsernameField(),
              CustomFormfield(
                  hintText: "Password",
                  height: MediaQuery.sizeOf(context).height * 0.1,
                  validateRegEx: PASSWORD_VALIDATION_REGEX,
                  obscureText: true,
                  onSaved: (value) {
                    password = value;
                  }),
              _registerButton(context)
            ],
          )),
    );
  }

  Widget _buildUsernameField() {
    final usernameState = ref.watch(checkUsernameAvailabilityProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                controller: _usernameController,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.none,
                autocorrect: false,
                onChanged: (_) {
                  if (usernameChecked || usernameAvailable) {
                    setState(() {
                      usernameChecked = false;
                      usernameAvailable = false;
                    });

                    ref
                        .read(checkUsernameAvailabilityProvider.notifier)
                        .reset();
                  }
                },
                validator: _validateUsername,
                decoration: const InputDecoration(
                  hintText: 'Username',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 55,
              child: OutlinedButton(
                onPressed:
                    usernameState.isLoading ? null : _checkUsernameAvailability,
                child: usernameState.isLoading
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Text('Check'),
              ),
            ),
          ],
        ),
        if (usernameState.hasValue && usernameState.value != null)
          Padding(
            padding: const EdgeInsets.only(
              left: 8,
              top: 4,
            ),
            child: Text(
              usernameState.value!
                  ? 'Username is available'
                  : 'Username is already taken',
              style: TextStyle(
                fontSize: 12,
                color: usernameState.value! ? Colors.green : Colors.red,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }

  Widget _pfpSelectionField() {
    return GestureDetector(
      onTap: () async {
        await ref
            .read(getImageFromGalleryProvider.notifier)
            .getImageFromGallery();
        final imageState = ref.read(getImageFromGalleryProvider);
        imageState.whenData((file) {
          if (file != null) {
            setState(() {
              selectedImage = file;
            });
          }
        });
      },
      child: CircleAvatar(
        radius: MediaQuery.sizeOf(context).width * 0.20,
        backgroundImage: selectedImage != null
            ? FileImage(selectedImage!)
            : NetworkImage(PLACEHOLDER_PFP, scale: 0.2) as ImageProvider,
      ),
    );
  }

  Widget _registerButton(BuildContext context) {
    return SizedBox(
      width: MediaQuery.sizeOf(context).width,
      child: MaterialButton(
        onPressed: () async {
          // Validate all form fields first
          if (!(_registerFormKey.currentState?.validate() ?? false)) {
            return;
          }

          // Profile picture is required
          if (selectedImage == null) {
            _showToast(
              'Please select a profile picture',
              Icons.warning,
            );
            return;
          }

          // Username must be checked before registration
          if (!usernameChecked || !usernameAvailable) {
            _showToast(
              'Please check username availability',
              Icons.warning,
            );
            return;
          }

          _registerFormKey.currentState?.save();

          // Get the latest username from the controller
          username = _usernameController.text.trim().toLowerCase();

          await ref.read(signupProvider.notifier).signup(
                email!,
                username!,
                password!,
                name!,
              );
        },
        color: Theme.of(context).colorScheme.primary,
        child: const Text(
          "Register",
          style: TextStyle(color: Colors.white),
        ),
      ),
    );
  }

  Widget _loginAccountLink(BuildContext context) {
    return Row(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text("Already have an account? "),
          GestureDetector(
            onTap: () {
              Navigator.of(context).pop();
            },
            child: const Text(
              "Sign In",
              style: TextStyle(fontWeight: FontWeight.w800, color: Colors.blue),
            ),
          )
        ]);
  }
}
