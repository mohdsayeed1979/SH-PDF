/// Centralized route paths + names for go_router.
class Routes {
  const Routes._();

  // Shell tabs
  static const home = '/';
  static const tools = '/tools';
  static const documents = '/documents';
  static const cv = '/cv';
  static const student = '/student';
  static const more = '/more';

  // Settings & account
  static const settings = '/settings';
  static const about = '/about';
  static const account = '/account';
  static const signIn = '/account/sign-in';
  static const signUp = '/account/sign-up';
  static const forgotPassword = '/account/forgot-password';

  // Search
  static const search = '/search';

  // Tool screens live under /tool/:id so they're deep-linkable.
  static const toolBase = '/tool';
  static String tool(String id) => '$toolBase/$id';
  static const toolParam = 'id';
}
