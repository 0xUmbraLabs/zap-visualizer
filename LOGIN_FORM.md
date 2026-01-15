# Login Form Component

A minimalist, accessible login form component built with Rails ERB templates and Tailwind CSS.

## Features

### Design
- **Minimalist aesthetic**: Clean, focused interface with generous whitespace
- **Dark mode by default**: Matches the app's slate-900 dark theme
- **Consistent styling**: Follows existing app patterns with green (#22c55e) accents
- **Monospace typography**: Tech-forward feel matching the "terminal" theme

### Accessibility
- **Full ARIA support**: Proper labels, descriptions, and live regions
- **Keyboard navigation**: Full keyboard support with visible focus states
- **Screen reader optimized**: Semantic HTML and aria-live announcements
- **Focus visible**: High-contrast focus rings for better keyboard navigation
- **Reduced motion**: Respects prefers-reduced-motion preference
- **High contrast mode**: Better colors for high-contrast mode users
- **Error handling**: Clear error messages with icon indicators

### User Experience
- **Password visibility toggle**: Show/hide password with eye icon
- **Remember me**: Option to stay signed in
- **Forgot password link**: Placeholder for password reset flow
- **Sign up link**: Placeholder for new user registration
- **Inline validation**: Real-time feedback on form fields
- **Hover states**: Subtle micro-interactions on interactive elements
- **Loading states**: Disabled button states during form submission

### Technical
- **Vanilla JavaScript**: No framework dependency
- **Form validation**: Client-side validation with server-side fallback
- **Responsive design**: Mobile-first approach
- **Security**: CSRF protection built-in
- **Performance**: Minimal JavaScript, CSS-only animations

## Usage

### Basic Login Page

```erb
<%= render "sessions/new" %>
```

This renders the complete login page with:
- Header section with title and emoji
- Login form card
- Form with email, password, remember me, and submit
- Error/success message handling
- Footer with security badges

### Standalone Form

```erb
<%= render "sessions/login_form" %>
```

This renders just the form component (without the page wrapper).

### Routes

```ruby
get "login", to: "sessions#new", as: :login
post "login", to: "sessions#create"
delete "logout", to: "sessions#destroy", as: :logout
```

### Controller

```ruby
class SessionsController < ApplicationController
  def new
  end

  def create
    email = params[:email]
    password = params[:password]
    remember_me = params[:remember_me] == "1"

    if authenticate_user(email, password)
      flash[:notice] = "Welcome back! Access granted."
      redirect_to root_path
    else
      flash[:alert] = "Email or password is incorrect."
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    flash[:notice] = "You have been logged out securely."
    redirect_to login_path
  end

  private

  def authenticate_user(email, password)
    # Your authentication logic here
    email.present? && password.present? && password.length >= 8
  end
end
```

## Accessibility Features

### Keyboard Shortcuts
- **Tab**: Navigate between fields
- **Shift + Tab**: Navigate backwards
- **Alt + P**: Toggle password visibility (when password field focused)
- **Enter**: Submit form
- **Space**: Toggle checkboxes

### Screen Reader Support
- All form fields have associated labels
- Password toggle announces "Password shown" or "Password hidden"
- Error messages use `role="alert"` for immediate attention
- Success messages use `role="status"` for non-intrusive feedback
- `aria-live="polite"` regions announce state changes

### Focus Management
- High-contrast green focus rings (2px solid #22c55e)
- Focus offset ensures visibility against all backgrounds
- Focus-visible only shows rings for keyboard navigation
- Tab order follows logical flow

### Visual Accessibility
- Large touch targets (minimum 44x44px)
- High contrast text ratios (WCAG AA compliant)
- Clear error indicators with icons
- Color-blind friendly (not relying on color alone)

## Customization

### Color Scheme

Edit the green accent color by replacing `#22c55e` and `text-green-500` with your brand color:

```erb
<!-- Replace green with your color -->
<%= label_tag :email, "EMAIL ADDRESS",
      class: "block text-xs font-mono mb-2 tracking-wider",
      style: "color: #YOUR_COLOR_HERE",
      for: "email-input" %>
```

### Typography

The form uses `font-mono` for labels. Change to sans-serif:

```erb
class="block text-xs mb-2 tracking-wider"
```

### Border Colors

Update border colors from `border-slate-600` and `border-green-500` to match your theme.

## Browser Support

- Chrome/Edge 90+
- Firefox 88+
- Safari 14+
- Mobile browsers (iOS Safari, Chrome Mobile)

## Security Notes

1. **CSRF Protection**: Enabled by default in Rails
2. **Password Masking**: Default with optional reveal
3. **Input Validation**: Both client and server-side
4. **Secure Autocomplete**: Proper autocomplete attributes
5. **HTTPS Required**: Recommended for production

## Future Enhancements

- Two-factor authentication integration
- Social login options (Google, GitHub, etc.)
- Biometric authentication (WebAuthn)
- Password strength meter
- Rate limiting for brute force protection
- Remember me with secure tokens
- Session timeout handling

## File Structure

```
app/
├── controllers/
│   └── sessions_controller.rb
├── views/
│   └── sessions/
│       ├── new.html.erb
│       └── _login_form.html.erb
└── config/
    └── routes.rb
```

## Credits

Built with:
- Rails 7.2
- Tailwind CSS 4
- Vanilla JavaScript (no framework)

## License

Same as the parent project.
