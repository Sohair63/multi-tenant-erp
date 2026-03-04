class LoginSerializer
  include Alba::Resource

  attributes :token

  one :user, resource: UserSerializer
  one :company, resource: CompanySerializer
end
