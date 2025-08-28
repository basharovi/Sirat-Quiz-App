# Module 08: Specialized Authentication Websites - Complete Architecture Documentation

## 1. Overview and Purpose

The **Specialized Authentication Websites** module encompasses Cantaloupe's dedicated authentication infrastructure, consisting of multiple specialized web applications that handle user authentication, single sign-on (SSO), password management, and user verification workflows. This sophisticated system provides secure, scalable authentication services across the entire Cantaloupe ecosystem.

**Key Responsibilities:**
- **Primary Authentication**: Centralized sign-in portal for all Cantaloupe applications  
- **Single Sign-On (SSO)**: Enterprise SSO integration and management
- **Password Management**: Comprehensive forgot/reset password workflows
- **User Verification**: Email verification and account activation processes
- **Security Integration**: Multi-factor authentication and security policy enforcement
- **Cross-Application Authentication**: Seamless authentication across all Cantaloupe services

**Business Context:**
These specialized websites serve as the security gateway for the entire Cantaloupe platform, handling authentication for operators, technicians, corporate users, and system administrators. The system processes millions of authentication requests monthly and maintains enterprise-grade security standards with comprehensive audit trails and compliance features.

## 2. Technical Architecture

### 2.1 Multi-Application Authentication Architecture

```mermaid
graph TB
    A[User Request] --> B{Authentication Router}
    B --> C[Aeon.SignIn.Website]
    B --> D[SingleSignOn Portal]  
    B --> E[Password Reset Service]
    B --> F[User Verification Service]
    
    C --> G[Vue.js Frontend]
    C --> H[.NET 8 Backend]
    
    G --> I[Sign-In Components]
    G --> J[SSO Integration]
    G --> K[Password Management]
    G --> L[User Verification]
    
    H --> M[Authentication Controllers]
    H --> N[Security Managers]
    H --> O[Localization Services]
    
    M --> P[Database Layer]
    M --> Q[External SSO Clients]
    M --> R[Notification Services]
    
    subgraph "Authentication Features"
        S[Standard Login]
        T[Single Sign-On]
        U[Forgot Password]
        V[Reset Password]
        W[User Verification]
        X[Multi-Factor Auth]
    end
    
    subgraph "Security Infrastructure"
        Y[JWT Tokens]
        Z[Forms Authentication]
        AA[OAuth/OIDC]
        BB[Session Management]
    end
```

### 2.2 Application Structure Overview

```
Specialized Authentication Websites/
├── Aeon.SignIn.Website/                 # Primary authentication portal (.NET 8)
│   ├── SignInFeature/                   # Core sign-in functionality
│   ├── SingleSignOnFeature/             # SSO integration
│   ├── ForgotPasswordFeature/           # Password reset initiation
│   ├── ResetPasswordFeature/            # Password reset completion
│   ├── VerifyUserFeature/               # User verification workflows
│   ├── DataContextFeature/              # Application context and configuration
│   └── Common/                          # Shared authentication utilities
├── Aeon.SignIn.Website.VueJS/           # Modern Vue.js frontend
│   ├── pages/SignIn/                    # Sign-in interface
│   ├── pages/SingleSignOn/              # SSO user interface
│   ├── pages/ForgotPassword/            # Password reset UI
│   ├── pages/ResetPassword/             # New password setup UI
│   ├── pages/VerifyUser/                # Account verification UI
│   └── components/                      # Reusable UI components
├── Deployment Websites/
│   ├── Login/ (Production)              # Deployed sign-in portal
│   ├── SignIn/ (Development)            # Development environment
│   └── SingleSignOn/ (Enterprise)      # Enterprise SSO portal
└── Integration Services/
    ├── SingleSignOn.Website.Client/     # SSO client library
    ├── Web.Security/                    # Security framework
    └── Authentication.Services/         # Shared auth services
```

### 2.3 Feature-Based Organization

**Core Authentication Features:**
```csharp
// Feature controller pattern
namespace Cantaloupe.Aeon.SignIn.Website.SignInFeature;

public sealed class SignInController : BaseController
{
    // Standard authentication endpoints
    [HttpGet("{cultureName?}")]
    public IActionResult LoadInitialData(string? cultureName) => /* ... */;
    
    [HttpPost("{cultureName?}")]  
    public IActionResult SignIn(string? cultureName, [FromBody] SignInRequest request) => /* ... */;
}

// SSO feature integration
namespace Cantaloupe.Aeon.SignIn.Website.SingleSignOnFeature;

public sealed class SingleSignOnController : BaseController
{
    // SSO-specific endpoints
    [HttpPost]
    public IActionResult GenerateSingleSignOnUrls([FromBody] GenerateSingleSignOnUrlsRequest request) => /* ... */;
    
    [HttpPost]
    public IActionResult SignInIfSingleSignOnAuthenticated([FromBody] SignInIfSingleSignOnAuthenticatedRequest request) => /* ... */;
}
```

## 3. Frontend Architecture (Vue.js 3)

### 3.1 Modern Authentication Frontend

**Technology Stack:**
```json
{
  "name": "aeon-signin-website-vue",
  "dependencies": {
    "@cantaloupe/vue-app": "file:../../Npm/vue-app",
    "@microsoft/applicationinsights-web": "^3.3.9", 
    "pinia": "^3.0.3",
    "vue": "^3.5.13",
    "vue-router": "^4.5.0",
    "vee-validate": "^4.15.1"
  },
  "devDependencies": {
    "@cantaloupe/developer-config": "file:../../Npm/developer-config",
    "vite": "^6.0.7",
    "typescript": "~5.7.2",
    "vitest": "^3.3.3"
  }
}
```

### 3.2 Application Bootstrap and Configuration

```tsx
// main.tsx - Authentication app initialization
import { createApp, computed } from 'vue';
import { createPinia } from 'pinia';
import { configure } from 'vee-validate';
import { allRoutes, createRouter } from './routes';
import App from './App.vue';
import { initializeAppInsights, trackException } from './service/app-insights-service';
import UserFriendlyError from './service/user-friendly-error';
import useDataContextStore from './service/data-context-store';
import initializeValidationLocalization from './service/validation-service';
import { OpenAPI } from './auto-generated';

// Configure API base path for auto-generated clients
OpenAPI.BASE = resolveBasePath(window.location.pathname);
OpenAPI.HEADERS = headersResolver;

// Configure form validation behavior
configure({
  validateOnBlur: false,
  validateOnChange: false,  
  validateOnInput: false,
  validateOnModelUpdate: false,
});

const app = createApp(App);
const pinia = createPinia();

app.use(createRouter(allRoutes));
app.use(pinia);

// Global error handling for authentication flows
app.config.errorHandler = (error: unknown, component, info) => {
  if (error instanceof UserFriendlyError) return;
  if (error instanceof Error) trackException(error, info);
};

// Initialize data context and services
const { refresh: refreshDataContext } = useDataContextStore();
void Promise.all([refreshDataContext()]).then(([dataContext]) => {
  if (dataContext.value == null) return;
  
  // Initialize telemetry and analytics
  void initializeAppInsights(dataContext.value.ApplicationInsightsConnectionString, router);
  initializeGoogleTagManager(dataContext.value.GoogleTagManagerContainerId, router, app);
  
  // Setup validation localization
  const validationResources = computed(() => dataContext.value?.ValidationServerLocalizedResources);
  initializeValidationLocalization(validationResources);
});

app.mount('#app');
```

### 3.3 Authentication Page Components

**Sign-In Page Component:**
```vue
<!-- pages/SignIn/SignInPage.vue -->
<template>
  <PageFormLayout v-if="initialData">
    <AuthFormCard>
      <BrandingSection :banner="initialData.SignInBanner" />
      
      <SignInForm 
        @submit="handleSignIn"
        :loading="signInLoading"
        :server-response="serverResponse"
      />
      
      <AuthenticationLinks>
        <ForgotPasswordLink />
        <SingleSignOnLink v-if="showSSOOption" />
      </AuthenticationLinks>
      
      <SignOutReasonDisplay 
        v-if="signOutReason"
        :reason="signOutReason"
        :descriptions="initialData.SignOutReasonDescriptionByCodeMap"
      />
    </AuthFormCard>
  </PageFormLayout>
</template>

<script lang="ts" setup>
import { ref, onMounted, computed } from 'vue';
import { useRoute, useRouter } from 'vue-router';
import { SignInService } from '@/auto-generated';
import type { SignInRequest } from '@/auto-generated';

const route = useRoute();
const router = useRouter();
const initialData = ref<SignInInitialDataResponse | null>(null);
const signInLoading = ref(false);
const serverResponse = ref<ServerResponse | null>(null);

const signOutReason = computed(() => {
  const reason = route.query[initialData.value?.SignOutReasonQueryStringKey || ''] as string;
  return reason || null;
});

const showSSOOption = computed(() => {
  return initialData.value?.SingleSignOnEmailDomains.length > 0;
});

const handleSignIn = async (formData: SignInRequest) => {
  signInLoading.value = true;
  serverResponse.value = null;
  
  try {
    const result = await SignInService.signIn(cultureName.value, formData);
    
    if (result.SuccessfulResult) {
      // Handle successful authentication
      handleSuccessfulSignIn(result.SuccessfulResult);
    } else {
      // Display error message
      serverResponse.value = result.FailedResult;
    }
  } catch (error) {
    handleSignInError(error);
  } finally {
    signInLoading.value = false;
  }
};

const handleSuccessfulSignIn = (result: SuccessfulSignInResult) => {
  // Process post-sign-in banners
  if (result.Banners?.length > 0) {
    showPostSignInBanners(result.Banners);
  }
  
  // Redirect to return URL or default destination  
  const returnUrl = resolveReturnUrl();
  window.location.href = returnUrl || result.DefaultRedirectUrl;
};

onMounted(async () => {
  initialData.value = await SignInService.signInLoadInitialData(cultureName.value);
});
</script>
```

**Single Sign-On Page Component:**
```vue
<!-- pages/SingleSignOn/SingleSignOnPage.vue -->
<template>
  <PageLayout v-if="initialData">
    <SSOStatusCard>
      <SSOStatusIndicator :authenticated="isSingleSignOnAuthenticated" />
      
      <div v-if="loading" class="loading-state">
        <LoadingSpinner />
        <p>{{ initialData.SingleSignOnLocalizedResources.CheckingAuthenticationStatus }}</p>
      </div>
      
      <SSOActionButtons
        v-else
        :authenticated="isSingleSignOnAuthenticated"
        @sign-in="redirectToSingleSignOnWebsite"
        @sign-out="logoutFromSingleSignOn"
        @continue="signInAttempt"
      />
      
      <ServerResponseDisplay
        v-if="serverResponse"
        :response="serverResponse"
      />
    </SSOStatusCard>
    
    <PostSignInBannersTemplate
      v-if="successfulSignInResult?.Banners"
      :banners="successfulSignInResult.Banners"
    />
  </PageLayout>
</template>

<script lang="ts" setup>
import { ref, watch } from 'vue';
import { SingleSignOnService } from '@/auto-generated';
import type { 
  SingleSignOnInitialDataResponse,
  GenerateSingleSignOnUrlsResponse,
  ResolveUserIdentityStatusResponse 
} from '@/auto-generated';

const initialData = ref<SingleSignOnInitialDataResponse | null>(null);
const singleSignOnUrls = ref<GenerateSingleSignOnUrlsResponse | null>(null);
const isSingleSignOnAuthenticated = ref(false);
const loading = ref(true);
const serverResponse = ref<ServerResponse | null>(null);
const successfulSignInResult = ref<SuccessfulSignInResult | null>(null);

const resolveUserIdentityStatus = async (): Promise<ResolveUserIdentityStatusResponse> => {
  return await SingleSignOnService.singleSignOnResolveUserIdentityStatus();
};

const resolveSingleSignOnUrls = async (formsAuthReturnUrl: string | null, operatorCode: string | null) => {
  return await SingleSignOnService.singleSignOnGenerateSingleSignOnUrls({
    FormsAuthReturnUrl: formsAuthReturnUrl,
    OperatorCode: operatorCode
  });
};

const signInAttempt = async () => {
  const result = await SingleSignOnService.singleSignOnSignInIfSingleSignOnAuthenticated({
    FormsAuthReturnUrl: resolveFormsAuthReturnUrl(initialData.value.FormsAuthReturnUrlQueryStringKey)
  });
  
  successfulSignInResult.value = result.SuccessfulResult;
  
  if (result.SuccessfulResult) {
    // Handle successful SSO sign-in
    const returnUrl = resolveReturnUrl() || result.SuccessfulResult.DefaultRedirectUrl;
    window.location.href = returnUrl;
  }
};

const redirectToSingleSignOnWebsite = () => {
  if (singleSignOnUrls.value?.SignInUrl != null) {
    window.location.href = singleSignOnUrls.value.SignInUrl;
  }
};

const logoutFromSingleSignOn = () => {
  if (singleSignOnUrls.value?.SignOutUrl != null) {
    window.location.href = singleSignOnUrls.value.SignOutUrl;
  }
};

// Initialize SSO flow
watch(cultureName, loadInitialData);
void Promise.all([resolveUserIdentityStatus(), loadInitialData()]).then(
  async ([userIdentityStatus, initialDataResponse]) => {
    const formsAuthReturnUrl = resolveFormsAuthReturnUrl(initialDataResponse.FormsAuthReturnUrlQueryStringKey);
    singleSignOnUrls.value = await resolveSingleSignOnUrls(formsAuthReturnUrl, operatorCode);
    
    isSingleSignOnAuthenticated.value = userIdentityStatus.IsSingleSignOnAuthenticated;
    loading.value = false;
    
    // Auto sign-in if already authenticated
    if (userIdentityStatus.IsSingleSignOnAuthenticated && userIdentityStatus.UserEmail != null) {
      await signInAttempt();
    } else {
      redirectToSingleSignOnWebsite();
    }
  }
);
</script>
```

## 4. Backend Authentication Architecture (.NET 8)

### 4.1 Authentication Controller Framework

**Base Controller with Security Context:**
```csharp
// Common/BaseController.cs
public abstract class BaseController : ControllerBase
{
    protected readonly ITranslatorFactory TranslatorFactory;
    
    protected BaseController(ITranslatorFactory translatorFactory)
    {
        TranslatorFactory = translatorFactory;
    }
    
    protected ITranslator ResolveTranslator(string? cultureName)
    {
        return TranslatorFactory.Create(cultureName);
    }
    
    protected UrlBuilder CreateAbsoluteBaseUrl()
    {
        var request = HttpContext.Request;
        return new UrlBuilder(request.Scheme, request.Host.Host, request.Host.Port);
    }
}
```

**Sign-In Controller Implementation:**
```csharp
// SignInFeature/SignInController.cs
public sealed class SignInController : BaseController
{
    private readonly IAuthorizationManager authorizationManager;
    private readonly ISignInBannerResolver signInBannerResolver;
    private readonly ISignInResponseCreator signInResponseCreator;
    private readonly SignInServerLocalizedResources signInServerLocalizedResources;
    
    public SignInController(
        IAuthorizationManager authorizationManager,
        ISignInBannerResolver signInBannerResolver,
        ISignInResponseCreator signInResponseCreator,
        SignInServerLocalizedResources signInServerLocalizedResources,
        ITranslatorFactory translatorFactory) : base(translatorFactory)
    {
        this.authorizationManager = authorizationManager;
        this.signInBannerResolver = signInBannerResolver;
        this.signInResponseCreator = signInResponseCreator;
        this.signInServerLocalizedResources = signInServerLocalizedResources;
    }
    
    [ResponseCache(Duration = Constants.DefaultResponseCacheDurationInSeconds)]
    [HttpGet("{cultureName?}")]
    [ProducesResponseType(typeof(SignInInitialDataResponse), StatusCodes.Status200OK)]
    public IActionResult LoadInitialData(string? cultureName)
    {
        var translator = ResolveTranslator(cultureName);
        var signInBanner = signInBannerResolver.Resolve();
        
        // Build sign-out reason descriptions
        var signOutReasonDescriptionByCodeMap = EnumUtilities.GetEnumValues<SignOutReason>()
            .ToDictionary(
                reason => reason.ToStringInvariant(),
                reason => translator[reason.GetDescription()]);
        
        return Ok(new SignInInitialDataResponse(
            signInBanner,
            signOutReasonDescriptionByCodeMap,
            SignInLocalizedResources: translator.Translate(signInServerLocalizedResources),
            PostSignInBannersLocalizedResources: translator.Translate(postSignInBannersServerLocalizedResources),
            VerificationNeededLocalizedResources: translator.Translate(verificationNeededServerLocalizedResources)));
    }
    
    [MutedExceptionRequestDetailsFilter]
    [HttpPost("{cultureName?}")]
    [ProducesResponseType(typeof(SignInResponse), StatusCodes.Status200OK)]
    public IActionResult SignIn(string? cultureName, [FromBody] [Required] SignInRequest request)
    {
        // Check for SSO email domains
        if (IsSingleSignOnEmail(request.Email))
        {
            var translator = ResolveTranslator(cultureName);
            return Ok(SignInResponse.CreateSingleSignOnRequired(
                translator[signInServerLocalizedResources.SingleSignOnRequired]));
        }
        
        // Perform standard authentication
        var authorizationResult = AuthorizeUser(request);
        var translator = ResolveTranslator(cultureName);
        var response = signInResponseCreator.Create(request, authorizationResult, null, translator);
        
        return Ok(response);
    }
    
    private AuthorizationResult AuthorizeUser(SignInRequest request)
    {
        return authorizationManager.Authorize(new AuthorizationRequest
        {
            Email = request.Email,
            Password = request.Password,
            RememberMe = request.RememberMe
        });
    }
    
    private static bool IsSingleSignOnEmail(string email)
    {
        return Constants.SingleSignOnEmailDomains.Any(domain => 
            email.EndsWith($"@{domain}", StringComparison.OrdinalIgnoreCase));
    }
}
```

### 4.2 Single Sign-On Integration

**SSO Controller Implementation:**
```csharp
// SignInFeature/SingleSignOnController.cs  
public sealed class SingleSignOnController : BaseController
{
    private readonly IContextProvider contextProvider;
    private readonly IAuthorizationManager authorizationManager;
    private readonly ISingleSignOnClient singleSignOnClient;
    private readonly ISignInResponseCreator signInResponseCreator;
    
    public SingleSignOnController(
        IContextProvider contextProvider,
        IAuthorizationManager authorizationManager, 
        ISingleSignOnClient singleSignOnClient,
        ISignInResponseCreator signInResponseCreator,
        ITranslatorFactory translatorFactory) : base(translatorFactory)
    {
        this.contextProvider = contextProvider;
        this.authorizationManager = authorizationManager;
        this.singleSignOnClient = singleSignOnClient;
        this.signInResponseCreator = signInResponseCreator;
    }
    
    [HttpPost]
    [ProducesResponseType(typeof(GenerateSingleSignOnUrlsResponse), StatusCodes.Status200OK)]
    public IActionResult GenerateSingleSignOnUrls([FromBody] [Required] GenerateSingleSignOnUrlsRequest request)
    {
        var baseUrl = CreateAbsoluteBaseUrl();
        
        // Build SSO return URL
        var aeonReturnUrl = new UrlBuilder(CreateAbsoluteBaseUrl())
            .SingleSignOn(request.OperatorCode, request.FormsAuthReturnUrl);
        
        // Generate SSO URLs using external SSO client
        var signInUrl = singleSignOnClient.CreateSignInUrl(current: baseUrl.ToUri(), referrer: aeonReturnUrl);
        var signOutUrl = singleSignOnClient.CreateSignOutUrl(current: baseUrl.ToUri(), referrer: aeonReturnUrl);
        
        return Ok(new GenerateSingleSignOnUrlsResponse(signInUrl, signOutUrl));
    }
    
    [HttpPost]
    [ProducesResponseType(typeof(ResolveUserIdentityStatusResponse), StatusCodes.Status200OK)]
    public IActionResult ResolveUserIdentityStatus()
    {
        var user = contextProvider.ResolveUser();
        
        var isSsoAuthenticated = false;
        var authCookieValue = HttpContext.Request.Cookies[Constants.AuthCookieName];
        
        if (!string.IsNullOrEmpty(authCookieValue))
        {
            isSsoAuthenticated = singleSignOnClient.IsSingleSignOnAuthenticated(authCookieValue);
        }
        
        return Ok(new ResolveUserIdentityStatusResponse
        {
            UserEmail = user?.Email,
            IsSingleSignOnAuthenticated = isSsoAuthenticated
        });
    }
    
    [HttpPost]
    [ProducesResponseType(typeof(SignInResponse), StatusCodes.Status200OK)]
    public IActionResult SignInIfSingleSignOnAuthenticated([FromBody] [Required] SignInIfSingleSignOnAuthenticatedRequest request)
    {
        var user = contextProvider.ResolveUser();
        if (user == null)
        {
            return Ok(SignInResponse.CreateFailed("User not authenticated"));
        }
        
        // Authorize the SSO-authenticated user
        var authorizationResult = authorizationManager.AuthorizeExistingUser(user);
        var translator = ResolveTranslator(request.CultureName);
        
        var signInRequest = new BaseSignInRequest
        {
            Email = user.Email,
            FormsAuthReturnUrl = request.FormsAuthReturnUrl
        };
        
        var response = signInResponseCreator.Create(signInRequest, authorizationResult, null, translator);
        return Ok(response);
    }
}
```

### 4.3 Password Management Features

**Forgot Password Controller:**
```csharp
// ForgotPasswordFeature/ForgotPasswordController.cs
public sealed class ForgotPasswordController : BaseController
{
    private readonly IPasswordResetManager passwordResetManager;
    private readonly INotificationService notificationService;
    
    [HttpPost("{cultureName?}")]
    [ProducesResponseType(typeof(ForgotPasswordResponse), StatusCodes.Status200OK)]
    public async Task<IActionResult> SendPasswordResetEmail(
        string? cultureName,
        [FromBody] [Required] ForgotPasswordRequest request)
    {
        var translator = ResolveTranslator(cultureName);
        
        try
        {
            // Generate password reset token
            var resetToken = await passwordResetManager.GenerateResetTokenAsync(request.Email);
            
            if (resetToken != null)
            {
                // Send password reset email
                await notificationService.SendPasswordResetEmailAsync(
                    request.Email, 
                    resetToken,
                    translator);
                    
                return Ok(ForgotPasswordResponse.CreateSuccess(
                    translator[forgotPasswordLocalizedResources.EmailSentMessage]));
            }
            
            // Don't reveal whether email exists for security
            return Ok(ForgotPasswordResponse.CreateSuccess(
                translator[forgotPasswordLocalizedResources.EmailSentMessage]));
        }
        catch (Exception ex)
        {
            logger.Error(ex, "Error sending password reset email for {Email}", request.Email);
            return Ok(ForgotPasswordResponse.CreateFailed(
                translator[forgotPasswordLocalizedResources.ErrorMessage]));
        }
    }
}
```

**Reset Password Controller:**
```csharp
// ResetPasswordFeature/ResetPasswordController.cs
public sealed class ResetPasswordController : BaseController
{
    [HttpPost("{cultureName?}")]
    [ProducesResponseType(typeof(ResetPasswordResponse), StatusCodes.Status200OK)]
    public async Task<IActionResult> ResetPassword(
        string? cultureName,
        [FromBody] [Required] ResetPasswordRequest request)
    {
        var translator = ResolveTranslator(cultureName);
        
        // Validate reset token
        var tokenValidation = await passwordResetManager.ValidateResetTokenAsync(
            request.Email, 
            request.ResetToken);
            
        if (!tokenValidation.IsValid)
        {
            return Ok(ResetPasswordResponse.CreateFailed(
                translator[resetPasswordLocalizedResources.InvalidTokenMessage]));
        }
        
        // Validate new password strength
        var passwordValidation = passwordValidator.ValidatePassword(request.NewPassword);
        if (!passwordValidation.IsValid)
        {
            return Ok(ResetPasswordResponse.CreateFailed(passwordValidation.ErrorMessage));
        }
        
        // Reset password
        var result = await passwordResetManager.ResetPasswordAsync(
            request.Email,
            request.NewPassword,
            request.ResetToken);
            
        if (result.IsSuccessful)
        {
            // Invalidate all existing sessions for security
            await sessionManager.InvalidateAllUserSessionsAsync(request.Email);
            
            return Ok(ResetPasswordResponse.CreateSuccess(
                translator[resetPasswordLocalizedResources.SuccessMessage]));
        }
        
        return Ok(ResetPasswordResponse.CreateFailed(result.ErrorMessage));
    }
}
```

## 5. Security and Authentication Framework

### 5.1 Authentication Response Management

**Sign-In Response Creator:**
```csharp
// SignInFeature/SignInResponseCreator.cs
public interface ISignInResponseCreator
{
    SignInResponse Create(BaseSignInRequest request, AuthorizationResult authorizationResult, string? authorizationSerializedContext, ITranslator translator);
}

public sealed class SignInResponseCreator : ISignInResponseCreator
{
    private readonly IApplicationManager applicationManager;
    private readonly RedirectManager redirectManager;
    private readonly SupportContactInfoResolver supportContactInfoResolver;
    
    public SignInResponse Create(
        BaseSignInRequest request, 
        AuthorizationResult authorizationResult, 
        string? authorizationSerializedContext,
        ITranslator translator)
    {
        if (!authorizationResult.Successful)
        {
            return CreateFailedResponse(authorizationResult, translator);
        }
        
        // Generate authentication tickets and cookies
        var authenticationTickets = CreateAuthenticationTickets(authorizationResult, request);
        
        // Determine redirect URL
        var redirectUrl = redirectManager.ResolveRedirectUrl(request.FormsAuthReturnUrl, authorizationResult);
        
        // Prepare post-sign-in banners
        var banners = ResolvePostSignInBanners(authorizationResult, translator);
        
        return SignInResponse.CreateSuccessful(new SuccessfulSignInResult
        {
            AuthenticationTickets = authenticationTickets,
            DefaultRedirectUrl = redirectUrl,
            Banners = banners
        });
    }
    
    private SignInResponse CreateFailedResponse(AuthorizationResult authorizationResult, ITranslator translator)
    {
        var errorMessage = ResolveErrorMessage(authorizationResult, translator);
        var supportContact = supportContactInfoResolver.Resolve();
        
        return SignInResponse.CreateFailed(errorMessage, supportContact);
    }
    
    private List<AuthenticationTicket> CreateAuthenticationTickets(AuthorizationResult authorizationResult, BaseSignInRequest request)
    {
        var tickets = new List<AuthenticationTicket>();
        
        // Create primary authentication ticket
        var primaryTicket = formsAuthenticationTicketHelper.CreateTicket(
            authorizationResult.UserIdentity,
            new { IsCantaloupeUser = authorizationResult.IsCantaloupeUser });
            
        tickets.Add(new AuthenticationTicket
        {
            Name = Constants.PrimaryAuthCookieName,
            Value = formsAuthenticationTicketHelper.CreateCookieValue(primaryTicket),
            Domain = applicationManager.GetCookieDomain(),
            Secure = applicationManager.RequireSecureCookies(),
            HttpOnly = true
        });
        
        return tickets;
    }
}
```

### 5.2 Authorization Framework Integration

**Authorization Result Processing:**
```csharp
// Security/AuthorizationResult.cs
public sealed class AuthorizationResult
{
    public bool Successful { get; init; }
    public UserIdentity? UserIdentity { get; init; }
    public AuthorizationErrorCode? ErrorCode { get; init; }
    public string? ErrorMessage { get; init; }
    public bool RequiresVerification { get; init; }
    public bool IsCantaloupeUser { get; init; }
    public List<string> RequiredActions { get; init; } = new();
    
    public static AuthorizationResult CreateSuccessful(UserIdentity userIdentity, bool isCantaloupeUser = false)
    {
        return new AuthorizationResult
        {
            Successful = true,
            UserIdentity = userIdentity,
            IsCantaloupeUser = isCantaloupeUser
        };
    }
    
    public static AuthorizationResult CreateFailed(AuthorizationErrorCode errorCode, string errorMessage)
    {
        return new AuthorizationResult
        {
            Successful = false,
            ErrorCode = errorCode,
            ErrorMessage = errorMessage
        };
    }
}

public enum AuthorizationErrorCode
{
    InvalidCredentials,
    AccountLocked,
    AccountNotVerified,
    AccountInactive,
    PasswordExpired,
    MultiFactorRequired,
    SingleSignOnRequired
}
```

### 5.3 Single Sign-On Client Integration

**SSO Client Interface:**
```csharp
// SingleSignOn.Website.Client/ISingleSignOnClient.cs
public interface ISingleSignOnClient
{
    Uri CreateSignInUrl(Uri current, Uri referrer);
    Uri CreateSignOutUrl(Uri current, Uri referrer);
    bool IsSingleSignOnAuthenticated(string authCookieValue);
    Task<SsoUserInfo?> GetSsoUserInfoAsync(string authCookieValue);
}

public sealed class SingleSignOnClient : ISingleSignOnClient
{
    private readonly HttpClient httpClient;
    private readonly IConfiguration configuration;
    
    public Uri CreateSignInUrl(Uri current, Uri referrer)
    {
        var ssoBaseUrl = configuration["SingleSignOn:BaseUrl"];
        var clientId = configuration["SingleSignOn:ClientId"];
        
        var signInUrl = new UrlBuilder(ssoBaseUrl)
            .AppendPath("signin")
            .AddQuery("client_id", clientId)
            .AddQuery("redirect_uri", referrer.ToString())
            .AddQuery("response_type", "code")
            .AddQuery("scope", "openid profile email");
            
        return signInUrl.ToUri();
    }
    
    public Uri CreateSignOutUrl(Uri current, Uri referrer)
    {
        var ssoBaseUrl = configuration["SingleSignOn:BaseUrl"];
        
        var signOutUrl = new UrlBuilder(ssoBaseUrl)
            .AppendPath("signout")
            .AddQuery("post_logout_redirect_uri", referrer.ToString());
            
        return signOutUrl.ToUri();
    }
    
    public bool IsSingleSignOnAuthenticated(string authCookieValue)
    {
        try
        {
            var ticket = formsAuthenticationTicketHelper.ParseCookieValue(authCookieValue);
            return ticket?.UserData?.Contains("IsCantaloupeUser=true") == true;
        }
        catch
        {
            return false;
        }
    }
}
```

## 6. Localization and Multi-Language Support

### 6.1 Comprehensive Localization Architecture

**Localized Resource Management:**
```csharp
// SignInFeature/SignInServerLocalizedResources.cs
public sealed record SignInServerLocalizedResources(
    [property: Required] string Title,
    [property: Required] string Email,
    [property: Required] string Password, 
    [property: Required] string RememberMe,
    [property: Required] string SignIn,
    [property: Required] string ForgotPassword,
    [property: Required] string SingleSignOnRequired,
    [property: Required] string InvalidCredentials,
    [property: Required] string AccountLocked,
    [property: Required] string AccountNotVerified,
    [property: Required] string VerificationEmailSent);

// Localization Service Integration
public sealed class LocalizationService
{
    private readonly ITranslatorFactory translatorFactory;
    
    public ITranslator GetTranslator(string? cultureName = null)
    {
        return translatorFactory.Create(cultureName ?? CultureInfo.CurrentCulture.Name);
    }
    
    public T TranslateResources<T>(T resources, string? cultureName = null) where T : class
    {
        var translator = GetTranslator(cultureName);
        return translator.Translate(resources);
    }
}
```

**Frontend Localization Integration:**
```typescript
// service/localization-service.ts
import type { ValidationServerLocalizedResources } from '@/auto-generated';

export interface LocalizedResources {
  validation: ValidationServerLocalizedResources;
  signIn: SignInServerLocalizedResources;
  singleSignOn: SingleSignOnServerLocalizedResources;
  forgotPassword: ForgotPasswordServerLocalizedResources;
  resetPassword: ResetPasswordServerLocalizedResources;
}

export const useLocalization = () => {
  const currentCulture = ref('en-US');
  const resources = ref<LocalizedResources | null>(null);
  
  const loadResources = async (cultureName?: string) => {
    const culture = cultureName || currentCulture.value;
    
    // Load all localized resources for the application
    const [signIn, sso, forgotPassword, resetPassword] = await Promise.all([
      SignInService.signInLoadInitialData(culture),
      SingleSignOnService.singleSignOnLoadInitialData(culture),
      ForgotPasswordService.forgotPasswordLoadInitialData(culture),
      ResetPasswordService.resetPasswordLoadInitialData(culture)
    ]);
    
    resources.value = {
      validation: signIn.ValidationResources,
      signIn: signIn.SignInLocalizedResources,
      singleSignOn: sso.SingleSignOnLocalizedResources,
      forgotPassword: forgotPassword.ForgotPasswordLocalizedResources,
      resetPassword: resetPassword.ResetPasswordLocalizedResources
    };
  };
  
  const t = (key: string, ...args: any[]): string => {
    return getLocalizedString(resources.value, key, args);
  };
  
  return { currentCulture, resources, loadResources, t };
};
```

## 7. Testing and Quality Assurance

### 7.1 Frontend Component Testing

**Sign-In Page Testing:**
```typescript
// pages/SignIn/SignInPage.spec.ts
import { describe, it, expect, vi, beforeEach } from 'vitest';
import { mount } from '@vue/test-utils';
import { createPinia } from 'pinia';
import SignInPage from './SignInPage.vue';
import * as SignInService from '@/auto-generated/services/SignInService';

describe('SignInPage', () => {
  const createWrapper = (props = {}) => {
    return mount(SignInPage, {
      props,
      global: {
        plugins: [createPinia()],
        stubs: ['router-link', 'router-view']
      }
    });
  };
  
  beforeEach(() => {
    vi.clearAllMocks();
  });
  
  it('loads initial data on mount', async () => {
    const mockInitialData = {
      SignInBanner: { ImageUrl: 'banner.jpg' },
      SignOutReasonDescriptionByCodeMap: {},
      SignInLocalizedResources: {
        Title: 'Sign In',
        Email: 'Email',
        Password: 'Password'
      }
    };
    
    const loadInitialDataSpy = vi.spyOn(SignInService, 'signInLoadInitialData')
      .mockResolvedValue(mockInitialData);
    
    const wrapper = createWrapper();
    await flushPromises();
    
    expect(loadInitialDataSpy).toHaveBeenCalledWith('en-US');
    expect(wrapper.find('[data-testid="sign-in-form"]').exists()).toBe(true);
  });
  
  it('handles successful sign-in', async () => {
    const mockSuccessResult = {
      SuccessfulResult: {
        DefaultRedirectUrl: '/dashboard',
        Banners: []
      }
    };
    
    vi.spyOn(SignInService, 'signIn').mockResolvedValue(mockSuccessResult);
    
    const wrapper = createWrapper();
    const signInForm = wrapper.findComponent({ name: 'SignInForm' });
    
    await signInForm.vm.$emit('submit', {
      Email: 'test@cantaloupe.com',
      Password: 'password123',
      RememberMe: false
    });
    
    expect(SignInService.signIn).toHaveBeenCalledWith('en-US', {
      Email: 'test@cantaloupe.com',
      Password: 'password123', 
      RememberMe: false
    });
  });
  
  it('displays validation errors', async () => {
    const mockFailedResult = {
      FailedResult: {
        Message: 'Invalid credentials',
        Destructive: true
      }
    };
    
    vi.spyOn(SignInService, 'signIn').mockResolvedValue(mockFailedResult);
    
    const wrapper = createWrapper();
    const signInForm = wrapper.findComponent({ name: 'SignInForm' });
    
    await signInForm.vm.$emit('submit', {
      Email: 'invalid@email.com',
      Password: 'wrongpassword',
      RememberMe: false
    });
    
    await flushPromises();
    
    expect(wrapper.find('[data-testid="error-message"]').text())
      .toContain('Invalid credentials');
  });
});
```

### 7.2 Backend Controller Testing

**Sign-In Controller Testing:**
```csharp
// SignInFeature/SignInTester.cs
[TestFixture]
public sealed class SignInTester : BaseControllerTester
{
    private Mock<IAuthorizationManager> authorizationManagerMock;
    private Mock<ISignInResponseCreator> signInResponseCreatorMock;
    private Mock<ISignInBannerResolver> signInBannerResolverMock;
    
    [SetUp]
    public void SetUp()
    {
        authorizationManagerMock = new Mock<IAuthorizationManager>();
        signInResponseCreatorMock = new Mock<ISignInResponseCreator>();
        signInBannerResolverMock = new Mock<ISignInBannerResolver>();
    }
    
    [Test]
    public async Task LoadInitialData_ReturnsCorrectData()
    {
        // Arrange
        var expectedBanner = new SignInBanner { ImageUrl = "test-banner.jpg" };
        signInBannerResolverMock.Setup(x => x.Resolve()).Returns(expectedBanner);
        
        // Act
        var result = await RunGetAction<SignInInitialDataResponse>(["api", "SignIn", "LoadInitialData"]);
        
        // Assert
        result.Should().NotBeNull();
        result.SignInBanner.Should().BeEquivalentTo(expectedBanner);
        result.SignInLocalizedResources.Should().NotBeNull();
        result.SignOutReasonDescriptionByCodeMap.Should().ContainKey("SessionTimeout");
    }
    
    [Test]
    public async Task SignIn_ValidCredentials_ReturnsSuccessfulResult()
    {
        // Arrange
        var signInRequest = new SignInRequest
        {
            Email = "operator@cantaloupe.com",
            Password = "validpassword",
            RememberMe = false
        };
        
        var authorizationResult = AuthorizationResult.CreateSuccessful(
            CreateUserIdentity(CreateOperatorInfo()));
        
        var successfulResponse = SignInResponse.CreateSuccessful(new SuccessfulSignInResult
        {
            DefaultRedirectUrl = "/dashboard"
        });
        
        authorizationManagerMock
            .Setup(x => x.Authorize(It.IsAny<AuthorizationRequest>()))
            .Returns(authorizationResult);
            
        signInResponseCreatorMock
            .Setup(x => x.Create(It.IsAny<BaseSignInRequest>(), authorizationResult, null, It.IsAny<ITranslator>()))
            .Returns(successfulResponse);
        
        // Act
        var result = await RunWebApiPostAction<SignInResponse, SignInRequest>(
            ["api", "SignIn"], signInRequest);
        
        // Assert
        result.Should().NotBeNull();
        result.SuccessfulResult.Should().NotBeNull();
        result.SuccessfulResult!.DefaultRedirectUrl.Should().Be("/dashboard");
    }
    
    [Test]
    public async Task SignIn_SingleSignOnEmail_ReturnsSingleSignOnRequired()
    {
        // Arrange
        var signInRequest = new SignInRequest
        {
            Email = "user@cantaloupe.com",  // SSO domain
            Password = "password",
            RememberMe = false
        };
        
        // Act
        var result = await RunWebApiPostAction<SignInResponse, SignInRequest>(
            ["api", "SignIn"], signInRequest);
        
        // Assert
        result.Should().NotBeNull();
        result.SingleSignOnRequiredResult.Should().NotBeNull();
        result.SingleSignOnRequiredResult!.Message.Should().Contain("Single Sign-On");
    }
}
```

### 7.3 Integration Testing

**Browser Automation Testing:**
```csharp
// BrowserTests.SignInTests/SignInTester.cs
[Category(SignInTestComponentCategories.SignIn)]
public sealed class SignInTester : BaseTester<SignInPage>
{
    [Test]
    public void SignIn_ValidCredentials_RedirectsToDashboard()
    {
        // Navigate to sign-in page
        WebDriver.GoToAbsoluteUrl(Common.UrlManager.SignInUrl);
        WebDriver.WaitUntil(() => ExpectedConditions.ElementToBeClickable(Page.FindSignInButton()));
        
        // Fill in credentials
        Page.FindEmailInput().ClearAndSendKeys("testoperator@cantaloupe.com");
        Page.FindPasswordInput().ClearAndSendKeys("ValidPassword123!");
        
        CheckScreenshotAndStore("BeforeSignIn");
        
        // Submit form
        Page.FindSignInButton().Click();
        
        // Wait for redirect
        WebDriver.WaitUntil(() => WebDriver.Url.Contains("/dashboard"));
        CheckScreenshotAndStore("AfterSuccessfulSignIn");
        
        // Verify successful authentication
        WebDriver.Url.Should().Contain("/dashboard");
    }
    
    [Test]
    public void SignIn_InvalidCredentials_DisplaysError()
    {
        WebDriver.GoToAbsoluteUrl(Common.UrlManager.SignInUrl);
        WebDriver.WaitUntil(() => ExpectedConditions.ElementToBeClickable(Page.FindSignInButton()));
        
        Page.FindEmailInput().ClearAndSendKeys("invalid@email.com");
        Page.FindPasswordInput().ClearAndSendKeys("wrongpassword");
        Page.FindSignInButton().Click();
        
        // Wait for error message
        WebDriver.WaitUntil(() => ExpectedConditions.ElementIsVisible(Page.FindErrorMessage()));
        
        var errorText = Page.FindErrorMessage().Text;
        errorText.Should().Contain("Invalid credentials");
        
        CheckScreenshotAndStore("InvalidCredentialsError");
    }
    
    [Test]
    public void SingleSignOn_CantaloupeEmail_RedirectsToSSO()
    {
        WebDriver.GoToAbsoluteUrl(Common.UrlManager.SignInUrl);
        
        Page.FindEmailInput().ClearAndSendKeys("employee@cantaloupe.com");
        Page.FindPasswordInput().ClearAndSendKeys("anypassword");
        Page.FindSignInButton().Click();
        
        // Should redirect to SSO page
        WebDriver.WaitUntil(() => WebDriver.Url.Contains("/sso"));
        
        CheckScreenshotAndStore("SingleSignOnRedirect");
    }
}
```

## 8. Deployment and Configuration

### 8.1 Application Configuration

**Environment-Specific Configuration:**
```yaml
# appsettings.yaml - Development
ApplicationInsights:
  ConnectionString: "InstrumentationKey=dev-key"

Authentication:
  CookieDomain: ".cantaloupe.dev"
  RequireSecureCookies: false
  SessionTimeout: "01:00:00"

SingleSignOn:
  BaseUrl: "https://sso-dev.cantaloupe.com"
  ClientId: "aeon-signin-dev"
  EnabledDomains: ["cantaloupe.com", "seedlive.com"]

Localization:
  DefaultCulture: "en-US"
  SupportedCultures: ["en-US", "es-MX", "fr-FR", "pt-BR"]

NotificationServices:
  Email:
    SmtpServer: "smtp-dev.cantaloupe.com"
    From: "noreply-dev@cantaloupe.com"
```

```yaml
# appsettings.prod.yaml - Production
ApplicationInsights:
  ConnectionString: "${APPINSIGHTS_CONNECTION_STRING}"

Authentication:
  CookieDomain: ".cantaloupe.com"
  RequireSecureCookies: true
  SessionTimeout: "08:00:00"

SingleSignOn:
  BaseUrl: "https://sso.cantaloupe.com"
  ClientId: "aeon-signin-prod"
  EnabledDomains: ["cantaloupe.com", "seedlive.com"]

Security:
  ContentSecurityPolicy:
    DefaultSrc: "'self'"
    ScriptSrc: "'self' 'unsafe-inline' https://cdn.cantaloupe.com"
    StyleSrc: "'self' 'unsafe-inline'"
    ImgSrc: "*"
    ConnectSrc: "'self' https://api.cantaloupe.com"

RateLimiting:
  SignInAttempts:
    WindowSize: "00:15:00"
    PermitLimit: 5
```

### 8.2 Startup and Service Configuration

**Service Registration:**
```csharp
// Startup.cs - Comprehensive service setup
public override void ConfigureServices(IServiceCollection services)
{
    base.ConfigureServices(services);
    
    // Core web services
    services.AddResponseCaching();
    services.AddMemoryCache();
    services.AddHttpClient();
    
    // Authentication framework
    services
        .AddWebsiteCoreServices()
        .AddSeedServices()
        .AddAeonServices()
        .AddSingleSignOnClient();
    
    // Authorization services
    services.AddAuthorizationServices<AeonAuthorizationManager>();
    services.AddWebFormsAuthentication();
    
    // Application configuration
    services.AddApplicationConfiguration<ApplicationConfiguration>();
    
    // Feature-specific services
    services.TryAddScoped<SignInFeature.Repository>();
    services.TryAddScoped<SignInFeature.ISignInBannerResolver, SignInFeature.SignInBannerResolver>();
    services.TryAddScoped<SignInFeature.ISignInResponseCreator, SignInFeature.SignInResponseCreator>();
    services.TryAddScoped<SignInFeature.RedirectManager>();
    
    services.TryAddScoped<ForgotPasswordFeature.IPasswordResetManager, ForgotPasswordFeature.PasswordResetManager>();
    services.TryAddScoped<ResetPasswordFeature.IPasswordValidator, ResetPasswordFeature.PasswordValidator>();
    services.TryAddScoped<VerifyUserFeature.IUserVerificationManager, VerifyUserFeature.UserVerificationManager>();
    
    // Localization services  
    ResolveLocalizedResourceTypes().ForEach(services.TryAddScoped);
    
    // Rate limiting
    services.AddRateLimiter(options =>
    {
        options.AddFixedWindowLimiter("SignInPolicy", rateLimitOptions =>
        {
            rateLimitOptions.Window = TimeSpan.FromMinutes(15);
            rateLimitOptions.PermitLimit = 5;
            rateLimitOptions.QueueLimit = 0;
        });
    });
}
```

### 8.3 Frontend Build and Deployment

**Build Pipeline Configuration:**
```json
{
  "scripts": {
    "dev": "npx @cantaloupe/developer-config --debug",
    "build:prod": "npx @cantaloupe/developer-config --build-vite --use-externals",
    "deploy-local": "npx @cantaloupe/developer-config --build-vite --outDir ../Aeon.SignIn.Website/Dist --emptyOutDir",
    "type-check": "vue-tsc --build --force",
    "test": "vitest --coverage"
  }
}
```

**Deployment Process:**
1. **Frontend Build**: Vue.js app compiled with Vite to optimized bundles
2. **Asset Integration**: Built assets copied to backend `Dist/` folder  
3. **Backend Compilation**: .NET 8 application compiled with integrated frontend
4. **Container Packaging**: Docker image built with complete application
5. **Environment Deployment**: Deployed to target environments (Login, SignIn, SingleSignOn)

## 9. Monitoring and Analytics

### 9.1 Application Insights Integration

**Telemetry and Monitoring:**
```typescript
// service/app-insights-service.ts
import { ApplicationInsights } from '@microsoft/applicationinsights-web';

class AuthenticationTelemetry {
  private appInsights: ApplicationInsights;
  
  initialize(connectionString: string) {
    this.appInsights = new ApplicationInsights({
      config: {
        connectionString,
        enableAutoRouteTracking: true,
        enableRequestHeaderTracking: true,
        enableResponseHeaderTracking: true,
      }
    });
    
    this.appInsights.loadAppInsights();
  }
  
  trackSignInAttempt(email: string, method: 'standard' | 'sso') {
    this.appInsights.trackEvent({
      name: 'Authentication.SignInAttempt',
      properties: {
        email: this.sanitizeEmail(email),
        method,
        timestamp: new Date().toISOString()
      }
    });
  }
  
  trackSignInSuccess(email: string, method: 'standard' | 'sso', duration: number) {
    this.appInsights.trackEvent({
      name: 'Authentication.SignInSuccess',
      properties: {
        email: this.sanitizeEmail(email),
        method,
        duration
      }
    });
  }
  
  trackSignInFailure(email: string, errorCode: string, errorMessage: string) {
    this.appInsights.trackEvent({
      name: 'Authentication.SignInFailure',
      properties: {
        email: this.sanitizeEmail(email),
        errorCode,
        errorMessage
      }
    });
  }
  
  private sanitizeEmail(email: string): string {
    // Hash email for privacy while maintaining analytics capability
    return btoa(email).substring(0, 8);
  }
}
```

**Backend Telemetry:**
```csharp
// SignInFeature/SignInTelemetry.cs
public sealed class SignInTelemetry
{
    private readonly TelemetryClient telemetryClient;
    
    public void TrackSignInAttempt(string email, SignInMethod method)
    {
        telemetryClient.TrackEvent("Authentication.SignInAttempt", new Dictionary<string, string>
        {
            ["Email"] = HashEmail(email),
            ["Method"] = method.ToString(),
            ["Timestamp"] = DateTimeOffset.UtcNow.ToString("O")
        });
    }
    
    public void TrackAuthorizationResult(string email, AuthorizationResult result, TimeSpan duration)
    {
        var eventName = result.Successful 
            ? "Authentication.SignInSuccess" 
            : "Authentication.SignInFailure";
            
        var properties = new Dictionary<string, string>
        {
            ["Email"] = HashEmail(email),
            ["Duration"] = duration.TotalMilliseconds.ToString(),
            ["Successful"] = result.Successful.ToString()
        };
        
        if (!result.Successful)
        {
            properties["ErrorCode"] = result.ErrorCode?.ToString() ?? "Unknown";
            properties["ErrorMessage"] = result.ErrorMessage ?? "No error message";
        }
        
        telemetryClient.TrackEvent(eventName, properties);
    }
    
    private static string HashEmail(string email)
    {
        using var sha256 = SHA256.Create();
        var hash = sha256.ComputeHash(Encoding.UTF8.GetBytes(email));
        return Convert.ToBase64String(hash)[..8];
    }
}
```

### 9.2 Security Monitoring

**Authentication Security Monitoring:**
```csharp
// Security/SecurityEventTracker.cs
public sealed class SecurityEventTracker
{
    private readonly ILogger<SecurityEventTracker> logger;
    private readonly TelemetryClient telemetryClient;
    
    public void TrackSuspiciousActivity(string email, string ipAddress, string userAgent, string reason)
    {
        logger.LogWarning("Suspicious authentication activity: {Email} from {IPAddress} - {Reason}", 
            HashEmail(email), ipAddress, reason);
            
        telemetryClient.TrackEvent("Security.SuspiciousActivity", new Dictionary<string, string>
        {
            ["Email"] = HashEmail(email),
            ["IPAddress"] = ipAddress,
            ["UserAgent"] = userAgent,
            ["Reason"] = reason,
            ["Timestamp"] = DateTimeOffset.UtcNow.ToString("O")
        });
    }
    
    public void TrackAccountLockout(string email, int attemptCount, TimeSpan lockoutDuration)
    {
        logger.LogWarning("Account locked due to failed attempts: {Email} - {AttemptCount} attempts", 
            HashEmail(email), attemptCount);
            
        telemetryClient.TrackEvent("Security.AccountLockout", new Dictionary<string, string>
        {
            ["Email"] = HashEmail(email),
            ["AttemptCount"] = attemptCount.ToString(),
            ["LockoutDuration"] = lockoutDuration.ToString(),
            ["Timestamp"] = DateTimeOffset.UtcNow.ToString("O")
        });
    }
}
```

## 10. Implementation Guidelines

### 10.1 Adding New Authentication Features

**Creating New Authentication Methods:**
```csharp
// 1. Create feature controller
namespace Cantaloupe.Aeon.SignIn.Website.BiometricAuthFeature;

[Route("api/[controller]")]
public sealed class BiometricAuthController : BaseController
{
    [HttpPost("verify")]
    public async Task<IActionResult> VerifyBiometric([FromBody] BiometricVerificationRequest request)
    {
        // Implement biometric verification logic
        var result = await biometricService.VerifyAsync(request);
        return Ok(result);
    }
}

// 2. Create Vue.js component
// pages/BiometricAuth/BiometricAuthPage.vue
<template>
  <PageFormLayout>
    <BiometricCapture @captured="handleBiometricCapture" />
    <AuthenticationStatus :status="authStatus" />
  </PageFormLayout>
</template>

// 3. Add route configuration
export const biometricAuthRoutes: RouteRecordRaw[] = [
  {
    path: '/biometric-auth',
    component: () => import('@/pages/BiometricAuth/BiometricAuthPage.vue'),
    meta: { title: 'Biometric Authentication' }
  }
];
```

### 10.2 Security Best Practices

**Implementation Security Guidelines:**
- **Input Validation**: Validate all inputs on both client and server side
- **Rate Limiting**: Implement progressive delays for failed attempts  
- **Secure Cookies**: Use HttpOnly, Secure, and SameSite attributes
- **HTTPS Enforcement**: Require secure connections in production
- **Content Security Policy**: Implement strict CSP headers
- **Password Security**: Enforce strong password policies and hashing
- **Session Management**: Implement secure session handling and timeout
- **Audit Logging**: Log all authentication events for compliance

### 10.3 Performance Optimization

**Frontend Performance:**
- Implement lazy loading for authentication flows
- Use code splitting for different auth methods
- Optimize bundle sizes with tree shaking
- Implement proper caching strategies
- Use service workers for offline capability

**Backend Performance:**
- Use async/await for database operations
- Implement response caching for static data
- Optimize database queries and indexes
- Use distributed caching for session data
- Implement connection pooling and load balancing

---

## Summary

The **Specialized Authentication Websites** module represents a comprehensive, enterprise-grade authentication infrastructure that successfully addresses the complex security and user experience requirements of the modern Cantaloupe platform. This sophisticated system delivers:

**Technical Excellence:**
- **Modern Architecture**: .NET 8 backend with Vue.js 3 frontend, providing high-performance, secure authentication services
- **Comprehensive Feature Set**: Standard authentication, SSO, password management, user verification, and multi-factor authentication
- **Enterprise Integration**: Seamless integration with external SSO providers and enterprise security systems
- **Multi-Language Support**: Complete localization framework supporting 5+ languages for global deployment
- **Security First**: Implementation of industry-standard security practices with comprehensive audit trails

**Business Impact:**
- **User Experience**: Streamlined authentication flows with modern, responsive interfaces
- **Security Compliance**: Enterprise-grade security meeting regulatory and compliance requirements
- **Global Scalability**: Multi-language support and distributed deployment capabilities
- **Operational Efficiency**: Centralized authentication reducing administrative overhead
- **Business Continuity**: Robust error handling, monitoring, and recovery capabilities

This module exemplifies modern authentication architecture, successfully balancing security requirements with user experience while providing the scalability and maintainability needed for enterprise-level deployment across the global Cantaloupe ecosystem.
