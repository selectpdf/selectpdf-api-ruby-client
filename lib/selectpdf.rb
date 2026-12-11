# frozen_string_literal: true

require 'net/https'
require 'json'
require 'fileutils'

#
# SelectPdf Online REST API Ruby client library. Contains HTML to PDF converter, PDF merge, PDF to text extractor, search PDF.
#
#
# Convert HTML to PDF
#
#  require 'selectpdf'
#  print "This is SelectPdf-#{SelectPdf::CLIENT_VERSION}\n"
#
#  url = 'https://selectpdf.com'
#  local_file = 'Test.pdf'
#  api_key = 'Your API key here'
#
#  begin
#    api = SelectPdf::HtmlToPdfClient.new(api_key)
#
#    api.page_size = SelectPdf::PageSize::A4
#    api.margins = 0
#    api.page_numbers = false
#    api.page_breaks_enhanced_algorithm = true
#
#    api.convert_url_to_file(url, local_file)
#  rescue SelectPdf::ApiException => e
#    print("An error occurred: #{e}")
#  end
#
# Merge PDFs from local disk or public url and save result into a file on disk.
#
#  require 'selectpdf'
#
#  $stdout.sync = true
#  
#  print "This is SelectPdf-#{SelectPdf::CLIENT_VERSION}\n"
#  
#  test_url = 'https://selectpdf.com/demo/files/selectpdf.pdf'
#  test_pdf = 'Input.pdf'
#  local_file = 'Result.pdf'
#  api_key = 'Your API key here'
#  
#  begin
#    client = SelectPdf::PdfMergeClient.new(api_key)
#  
#    # set parameters - see full list at https://selectpdf.com/pdf-merge-api/
#  
#    # specify the pdf files that will be merged (order will be preserved in the final pdf)
#    client.add_file(test_pdf) # add PDF from local file
#    client.add_url_file(test_url) # add PDF from public url
#    # client.add_file(test_pdf, 'pdf_password') # add PDF (that requires a password) from local file
#    # client.add_url_file(test_url, 'pdf_password') # add PDF (that requires a password) from public url
#  
#    print "Starting pdf merge ...\n"
#  
#    # merge pdfs to local file
#    client.save_to_file(local_file)
#  
#    # merge pdfs to memory
#    # pdf = client.save
#  
#    print "Finished! Number of pages: #{client.number_of_pages}.\n"
#  
#    # get API usage
#    usage_client = SelectPdf::UsageClient.new(api_key)
#    usage = usage_client.get_usage(false)
#    print("Usage: #{usage}\n")
#    print('Conversions remained this month: ', usage['available'], "\n")
#  rescue SelectPdf::ApiException => e
#    print("An error occurred: #{e}")
#  end
#
# Extract text from PDF
#
#  require 'selectpdf'
#
#  $stdout.sync = true
#
#  print "This is SelectPdf-#{SelectPdf::CLIENT_VERSION}\n"
#
#  test_url = 'https://selectpdf.com/demo/files/selectpdf.pdf'
#  test_pdf = 'Input.pdf'
#  local_file = 'Result.txt'
#  api_key = 'Your API key here'
#
#  begin
#    client = SelectPdf::PdfToTextClient.new(api_key)
#
#    # set parameters - see full list at https://selectpdf.com/pdf-to-text-api/
#    client.start_page = 1 # start page (processing starts from here)
#    client.end_page = 0 # end page (set 0 to process file til the end)
#    client.output_format = SelectPdf::OutputFormat::TEXT # set output format (Text or HTML)
#
#    print "Starting pdf to text ...\n"
#
#    # convert local pdf to local text file
#    client.text_from_file_to_file(test_pdf, local_file)
#
#    # extract text from local pdf to memory
#    # text = client.text_from_file(test_pdf)
#    # print text
#
#    # convert pdf from public url to local text file
#    # client.text_from_url_to_file(test_url, local_file)
#
#    # extract text from pdf from public url to memory
#    # text = client.text_from_url(test_url)
#    # print text
#
#    print "Finished! Number of pages processed: #{client.number_of_pages}.\n"
#
#    # get API usage
#    usage_client = SelectPdf::UsageClient.new(api_key)
#    usage = usage_client.get_usage(false)
#    print("Usage: #{usage}\n")
#    print('Conversions remained this month: ', usage['available'], "\n")
#  rescue SelectPdf::ApiException => e
#    print("An error occurred: #{e}")
#  end
#
# Search Pdf
#
#    require 'selectpdf'
#
#    $stdout.sync = true
#    
#    print "This is SelectPdf-#{SelectPdf::CLIENT_VERSION}\n"
#    
#    test_url = 'https://selectpdf.com/demo/files/selectpdf.pdf'
#    test_pdf = 'Input.pdf'
#    api_key = 'Your API key here'
#    
#    begin
#      client = SelectPdf::PdfToTextClient.new(api_key)
#    
#      # set parameters - see full list at https://selectpdf.com/pdf-to-text-api/
#      client.start_page = 1 # start page (processing starts from here)
#      client.end_page = 0 # end page (set 0 to process file til the end)
#      client.output_format = SelectPdf::OutputFormat::TEXT # set output format (Text or HTML)
#    
#      print "Starting search pdf ...\n"
#    
#      # search local pdf
#      results = client.search_file(test_pdf, 'pdf')
#    
#      # search pdf from public url
#      # results = client.search_url(test_url, 'pdf')
#    
#      print "Search results: #{results}.\nSearch results count: #{results.length}\n"
#    
#      print "Finished! Number of pages processed: #{client.number_of_pages}.\n"
#    
#      # get API usage
#      usage_client = SelectPdf::UsageClient.new(api_key)
#      usage = usage_client.get_usage(false)
#      print("Usage: #{usage}\n")
#      print('Conversions remained this month: ', usage['available'], "\n")
#    rescue SelectPdf::ApiException => e
#      print("An error occurred: #{e}")
#    end
#
module SelectPdf
  # Multipart/form-data boundary
  MULTIPART_FORM_DATA_BOUNDARY = '------------SelectPdf_Api_Boundry_$'

  # New line
  NEW_LINE = "\r\n"

  # Library version
  CLIENT_VERSION = '1.7.0'

  # Default base URL of the SelectPdf API. Every API endpoint is built from the base URL.
  DEFAULT_API_BASE_URL = 'https://selectpdf.com'

  # Environment variable that sets the base URL of the SelectPdf API when no base URL is set in code.
  API_BASE_URL_ENVIRONMENT_VARIABLE = 'SELECTPDF_API_BASE_URL'

  # API endpoint paths, relative to the base URL.
  CONVERT_ENDPOINT_PATH = '/api2/convert/'
  ASYNC_ENDPOINT_PATH = '/api2/asyncjob/'
  WEB_ELEMENTS_ENDPOINT_PATH = '/api2/webelements/'
  private_constant :CONVERT_ENDPOINT_PATH, :ASYNC_ENDPOINT_PATH, :WEB_ELEMENTS_ENDPOINT_PATH

  @global_api_base_url = nil

  class << self
    # Base URL of the SelectPdf API for all the clients created afterwards, set with global_api_base_url=. Nil if not set.
    attr_reader :global_api_base_url

    # Set the base URL of the SelectPdf API for all the clients created afterwards (for example https://api.example.com).
    # A base URL set on a client (constructor or api_base_url=) takes precedence. Nil or empty removes the global setting.
    #
    # @param base_url API base URL.
    def global_api_base_url=(base_url)
      @global_api_base_url = normalize_api_base_url(base_url)
    end

    # Normalize a base URL: strip it and remove the trailing slashes. Nil if empty.
    def normalize_api_base_url(base_url)
      return nil if base_url.nil?

      url = base_url.to_s.strip.sub(%r{/+\z}, '')
      url.empty? ? nil : url
    end

    # Resolve the base URL. Precedence: set in code (client, then global) > environment variable > default.
    def resolve_api_base_url(base_url)
      normalize_api_base_url(base_url) ||
        @global_api_base_url ||
        normalize_api_base_url(ENV[API_BASE_URL_ENVIRONMENT_VARIABLE]) ||
        DEFAULT_API_BASE_URL
    end

    private :normalize_api_base_url
  end

  # Default upgrade URL displayed in demo-mode error messages.
  DEMO_UPGRADE_URL = 'https://selectpdf.com/pricing/'

  attr_reader :code, :message
  #
  # Exception thrown by SelectPdf API Client.
  #
  class ApiException < RuntimeError
    # Class constructor
    def initialize(message, code = nil)
      super()
      @message = message
      @code = code
    end

    # Get complete error message
    def to_s
      @code ? "(#{@code}) #{@message}" : @message
    end
  end

  # Exception raised when the keyless demo endpoint refuses a request because of a rate limit (HTTP 429 or 503).
  # Inspect reason to distinguish:
  # * per_ip - the source IP exceeded its hourly conversion budget
  # * concurrency - too many demo conversions are running right now
  # * daily_cap - the global demo budget for today has been reached
  class DemoRateLimitException < ApiException
    # HTTP status code returned by the server (429 or 503).
    attr_reader :status_code

    # Machine-readable rate-limit reason: per_ip, concurrency or daily_cap.
    attr_reader :reason

    # Seconds the client should wait before retrying (parsed from the Retry-After header). Zero if absent.
    attr_reader :retry_after

    # URL the user can visit to upgrade out of demo mode.
    attr_reader :upgrade_url

    # The raw JSON body the server returned, for diagnostics / logging.
    attr_reader :response_body

    # Constructor invoked by the client when the demo endpoint returns a rate-limit error.
    #
    # @param status_code HTTP status code.
    # @param reason Rate-limit reason.
    # @param retry_after Seconds to wait before retrying.
    # @param upgrade_url Upgrade URL.
    # @param response_body Raw JSON body.
    def initialize(status_code, reason, retry_after, upgrade_url, response_body)
      upgrade = upgrade_url.nil? || upgrade_url.empty? ? DEMO_UPGRADE_URL : upgrade_url
      retry_after = retry_after.to_i
      retry_text = retry_after > 0 ? " Retry after #{retry_after}s." : ''
      super("(#{status_code}) Demo rate limit reached (reason=#{reason || '?'}).#{retry_text} Upgrade at #{upgrade}.")

      @status_code = status_code
      @reason = reason || ''
      @retry_after = retry_after
      @upgrade_url = upgrade
      @response_body = response_body
    end
  end

  # Exception raised when the demo safety guard rejects a request because a URL field references a non-public host (HTTP 400).
  # Inspect field for which parameter was rejected and reason for why.
  class DemoSafetyException < ApiException
    # HTTP status code returned by the server (400).
    attr_reader :status_code

    # Which input field was rejected: url, html, base_url, header_url, footer_url.
    attr_reader :field

    # Why the field was rejected: blocked_host, private_ip, loopback, link_local, cgnat, metadata, multicast, bad_scheme, bad_url, inline_internal_ref:<sub-reason>.
    attr_reader :reason

    # The raw JSON body the server returned, for diagnostics / logging.
    attr_reader :response_body

    # Constructor invoked by the client when the demo safety guard rejects a URL field.
    #
    # @param status_code HTTP status code.
    # @param field Rejected field.
    # @param reason Rejection reason.
    # @param response_body Raw JSON body.
    def initialize(status_code, field, reason, response_body)
      super("(#{status_code}) Demo safety guard rejected #{field || '?'} (reason=#{reason || '?'}). Demo conversions cannot fetch internal/private hosts.")

      @status_code = status_code
      @field = field || ''
      @reason = reason || ''
      @response_body = response_body
    end
  end

  # Exception raised when the caller tried to use a feature that demo mode does not support - most commonly PDF passwords.
  # For paid keys, this exception is never raised.
  class DemoUnsupportedException < ApiException
    # HTTP status code returned by the server (400). Zero if the exception was raised by the local client guard before the request was sent.
    attr_reader :status_code

    # Which feature is unsupported: user_password, owner_password, async.
    attr_reader :field

    # URL the user can visit to upgrade out of demo mode.
    attr_reader :upgrade_url

    # The raw JSON body the server returned, for diagnostics / logging. Nil when raised by the local client guard.
    attr_reader :response_body

    # Constructor. Pass status_code 0 (and no body) for the local client-side guard that runs before the request is sent.
    #
    # @param status_code HTTP status code (0 for the local client guard).
    # @param field Unsupported feature.
    # @param upgrade_url Upgrade URL.
    # @param response_body Raw JSON body.
    def initialize(status_code, field, upgrade_url = nil, response_body = nil)
      upgrade = upgrade_url.nil? || upgrade_url.empty? ? DEMO_UPGRADE_URL : upgrade_url
      if status_code.to_i == 0
        super("Feature '#{field || '?'}' is not available in demo mode. Construct HtmlToPdfClient with a paid API key, or upgrade at #{DEMO_UPGRADE_URL}.")
      else
        super("(#{status_code}) Feature '#{field || '?'}' is not available in demo mode. Upgrade at #{upgrade}.")
      end

      @status_code = status_code.to_i
      @field = field || ''
      @upgrade_url = upgrade
      @response_body = response_body
    end
  end

  # Base class for API clients. Do not use this directly.
  class ApiClient
    # API endpoint
    attr_reader :api_endpoint

    # API endpoint
    attr_writer :api_endpoint

    # API async jobs endpoint
    attr_reader :api_async_endpoint

    # API async jobs endpoint
    attr_writer :api_async_endpoint

    # API web elements endpoint
    attr_reader :api_web_elements_endpoint

    # API web elements endpoint
    attr_writer :api_web_elements_endpoint

    # API base URL. Every endpoint is built from it.
    attr_reader :api_base_url

    # Ping interval in seconds for asynchronous calls. Default value is 3 seconds.
    attr_reader :async_calls_ping_interval

    # Ping interval in seconds for asynchronous calls. Default value is 3 seconds.
    attr_writer :async_calls_ping_interval

    # Maximum number of pings for asynchronous calls. Default value is 1,000 pings.
    attr_reader :async_calls_max_pings

    # Maximum number of pings for asynchronous calls. Default value is 1,000 pings.
    attr_writer :async_calls_max_pings

    # Number of pages of the pdf document resulted from the conversion.
    attr_reader :number_of_pages

    # Subscription monthly conversion limit reported by the server (X-SelectPdf-Credits-Total response header).
    # -1 = unlimited (Dedicated tier). Nil = the most recent response did not include credit info (e.g. demo endpoint, error response).
    attr_reader :credits_total

    # Conversions remaining in the current month reported by the server (X-SelectPdf-Credits-Remaining response header).
    # -1 = unlimited (Dedicated tier). Nil = the most recent response did not include credit info.
    attr_reader :credits_remaining

    # Endpoint mode of the most recent response (X-SelectPdf-Mode response header): "production" or "demo".
    # Empty when the response did not include the header (older server, or non-conversion endpoint).
    attr_reader :mode

    # Server-side execution path of the most recent response (X-SelectPdf-Execution response header): "in-process" or "worker".
    # Empty for endpoints that do not perform a conversion (e.g. usage, web elements).
    attr_reader :execution_mode

    # Class constructor
    def initialize
      # API base URL
      @api_base_url = SelectPdf.resolve_api_base_url(nil)

      # Path of the main API endpoint, relative to the base URL.
      @api_endpoint_path = CONVERT_ENDPOINT_PATH

      # API endpoint
      @api_endpoint = @api_base_url + @api_endpoint_path

      # API async jobs endpoint
      @api_async_endpoint = @api_base_url + ASYNC_ENDPOINT_PATH

      # API web elements endpoint
      @api_web_elements_endpoint = @api_base_url + WEB_ELEMENTS_ENDPOINT_PATH

      # Parameters that will be sent to the API.
      @parameters = {}

      # HTTP Headers that will be sent to the API.
      @headers = {}

      # Files that will be sent to the API.
      @files = {}

      # Binary data that will be sent to the API.
      @binary_data = {}

      # Number of pages of the pdf document resulted from the conversion.
      @number_of_pages = 0

      # Job ID for asynchronous calls or for calls that require a second request.
      @job_id = ''

      # Last HTTP status code.
      @last_http_code = 0

      # Response telemetry.
      @credits_total = nil
      @credits_remaining = nil
      @mode = ''
      @execution_mode = ''

      # Ping interval in seconds for asynchronous calls. Default value is 3 seconds.
      @async_calls_ping_interval = 3

      # Maximum number of pings for asynchronous calls. Default value is 1,000 pings.
      @async_calls_max_pings = 1000
    end

    # Set the base URL of the SelectPdf API for this client (for example https://api.example.com).
    # Every endpoint of the client is built from it, except the endpoints changed with api_endpoint=, api_async_endpoint= or api_web_elements_endpoint=.
    # Nil or empty goes back to the global base URL (SelectPdf.global_api_base_url=), then to the SELECTPDF_API_BASE_URL environment variable,
    # then to the default (https://selectpdf.com).
    #
    # @param base_url API base URL.
    def api_base_url=(base_url)
      old_base_url = @api_base_url
      @api_base_url = SelectPdf.resolve_api_base_url(base_url)

      # endpoints that were changed explicitly are kept
      @api_endpoint = @api_base_url + @api_endpoint_path if @api_endpoint == old_base_url + @api_endpoint_path
      @api_async_endpoint = @api_base_url + ASYNC_ENDPOINT_PATH if @api_async_endpoint == old_base_url + ASYNC_ENDPOINT_PATH
      if @api_web_elements_endpoint == old_base_url + WEB_ELEMENTS_ENDPOINT_PATH
        @api_web_elements_endpoint = @api_base_url + WEB_ELEMENTS_ENDPOINT_PATH
      end
    end

    # Set the path of the main API endpoint, relative to the base URL.
    #
    # @param endpoint_path Endpoint path (for example /api2/pdfmerge/).
    def api_endpoint_path=(endpoint_path)
      @api_endpoint = @api_base_url + endpoint_path if @api_endpoint == @api_base_url + @api_endpoint_path
      @api_endpoint_path = endpoint_path
    end
    protected :api_endpoint_path=

    # Create a POST request.
    #
    # @param out_stream Output response to this stream, if specified.
    # @return If output stream is not specified, return response.
    def perform_post(out_stream = nil)
      uri = URI(@api_endpoint)
      request = Net::HTTP::Post.new uri.request_uri
      request.set_form_data(@parameters)
      request['Content-Type'] = 'application/x-www-form-urlencoded'

      execute_request(uri, request, out_stream)
    end
    protected :perform_post

    # Create a multipart/form-data POST request (that can handle file uploads).
    #
    # @param out_stream Output response to this stream, if specified.
    # @return If output stream is not specified, return response.
    def perform_post_as_multipart_formdata(out_stream = nil)
      uri = URI(@api_endpoint)
      request = Net::HTTP::Post.new uri.request_uri
      request.body = encode_multipart_form_data
      request['Content-Type'] = "multipart/form-data; boundary=#{MULTIPART_FORM_DATA_BOUNDARY}"
      request['Content-Length'] = request.body.bytesize.to_s

      execute_request(uri, request, out_stream)
    end
    protected :perform_post_as_multipart_formdata

    # Send a prepared request and process the response.
    #
    # @param uri Endpoint URI.
    # @param request Prepared POST request.
    # @param out_stream Output response to this stream, if specified.
    # @return If output stream is not specified, return response.
    def execute_request(uri, request, out_stream)
      # reset results
      reset_results

      # add headers
      request['selectpdf-api-client'] = "ruby-#{RUBY_VERSION}-#{CLIENT_VERSION}"
      @headers.each do |key, value|
        request[key] = value
      end

      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = @api_endpoint.downcase.start_with?('https')
      http.read_timeout = 600 # timeout in seconds 600s=10minutes

      http.start do |connection|
        connection.request request do |response|
          @last_http_code = response.code.to_i

          if response.is_a?(Net::HTTPAccepted)
            # request accepted (for asynchronous jobs)
            read_response_headers(response)

            return nil
          elsif response.is_a?(Net::HTTPSuccess)
            # all ok
            read_response_headers(response)

            return response.body unless out_stream # return response if out_stream is not provided

            # out_steam is provided - write to it
            response.read_body do |chunk|
              out_stream.write chunk
            end

            return nil
          else
            # error - get error message
            body = response.body.to_s.dup.force_encoding('UTF-8')

            # The demo endpoint returns JSON error bodies for 400 / 413 / 429 / 503.
            # Parse those into typed exceptions so callers can react programmatically.
            if response['Content-Type'].to_s.downcase.include?('application/json')
              demo_exception = build_demo_exception(response.code.to_i, body, response['Retry-After'])
              raise demo_exception unless demo_exception.nil?
            end

            raise ApiException.new(body, response.code), body
          end
        end
      end
    rescue ApiException
      raise
    rescue SocketError => e
      raise ApiException.new("Socket Error: #{e}"), "Socket Error: #{e}"
    rescue Timeout::Error
      raise ApiException.new('Connection Timeout: 600s exceeded'), 'Connection Timeout: 600s exceeded'
    rescue OpenSSL::SSL::SSLError => e
      raise ApiException.new("SSL Error: #{e}"), "SSL Error: #{e}"
    rescue StandardError => e
      raise ApiException.new("Connection refused: #{e}"), "Connection refused: #{e}"
    end
    private :execute_request

    # Reset the results of the previous call.
    def reset_results
      @number_of_pages = 0
      @job_id = ''
      @last_http_code = 0
      @credits_total = nil
      @credits_remaining = nil
      @mode = ''
      @execution_mode = ''
    end
    private :reset_results

    # Read the standard X-SelectPdf-* response headers.
    #
    # @param response HTTP response.
    def read_response_headers(response)
      pages = response['X-SelectPdf-Pages']
      @number_of_pages = pages.to_i unless pages.nil? || pages.empty?

      job_id = response['X-SelectPdf-Job-Id']
      @job_id = job_id unless job_id.nil? || job_id.empty?

      @credits_total = parse_int_header(response['X-SelectPdf-Credits-Total'])
      @credits_remaining = parse_int_header(response['X-SelectPdf-Credits-Remaining'])

      mode = response['X-SelectPdf-Mode']
      @mode = mode unless mode.nil? || mode.empty?

      execution_mode = response['X-SelectPdf-Execution']
      @execution_mode = execution_mode unless execution_mode.nil? || execution_mode.empty?

      begin
        on_response_headers_received(response)
      rescue StandardError
        # ignore errors in subclass header processing
        nil
      end
    end
    private :read_response_headers

    # Hook called after a successful response, with the raw response.
    # Subclasses can override it to capture endpoint-specific headers. Default implementation does nothing.
    #
    # @param response HTTP response.
    def on_response_headers_received(response); end
    protected :on_response_headers_received

    # Parse an integer header value.
    #
    # @param value Header value.
    # @return Integer value or nil if the value is missing or not an integer.
    def parse_int_header(value)
      return nil if value.nil?

      value = value.strip
      return nil unless value =~ /\A[-+]?\d+\z/

      value.to_i
    end
    private :parse_int_header

    # Build a typed demo exception from a JSON error body returned by the demo endpoint.
    #
    # The demo endpoint returns structured JSON for 400 / 413 / 429 / 503 errors:
    #   {"error":"rate_limited","reason":"per_ip","upgrade":"..."}
    #   {"error":"unsafe_url","field":"url","reason":"private_ip"}
    #   {"error":"unsupported_in_demo","field":"user_password","upgrade":"..."}
    #   {"error":"body_too_large","max_bytes":1048576,"upgrade":"..."}
    #
    # @param status_code HTTP status code.
    # @param body Response body.
    # @param retry_after_header Value of the Retry-After header.
    # @return The exception to raise, or nil if the body is not a demo error.
    def build_demo_exception(status_code, body, retry_after_header)
      return nil if body.nil? || body.empty?

      begin
        json = JSON.parse(body)
      rescue JSON::ParserError
        return nil
      end
      return nil unless json.is_a?(Hash)

      error = json_string(json, 'error')
      return nil if error.nil? || error.empty?

      reason = json_string(json, 'reason')
      field = json_string(json, 'field')
      upgrade = json_string(json, 'upgrade')

      retry_after = 0
      retry_after = retry_after_header.strip.to_i if retry_after_header.to_s.strip =~ /\A\d+\z/

      case error
      when 'rate_limited'
        DemoRateLimitException.new(status_code, reason, retry_after, upgrade, body)
      when 'unsafe_url'
        DemoSafetyException.new(status_code, field, reason, body)
      when 'unsupported_in_demo'
        DemoUnsupportedException.new(status_code, field, upgrade, body)
      when 'body_too_large'
        message = "(#{status_code}) Demo request body exceeds the demo cap. Upgrade at #{upgrade || DEMO_UPGRADE_URL}."
        ApiException.new(message)
      end
    end
    private :build_demo_exception

    # Get a top-level JSON field as string.
    def json_string(json, field)
      value = json[field]
      value.nil? ? nil : value.to_s
    end
    private :json_string

    # Encode data for multipart POST
    def encode_multipart_form_data
      data = String.new # binary (ASCII-8BIT) buffer

      # encode regular parameters
      @parameters.each do |key, value|
        next if value.nil?

        data << "--#{MULTIPART_FORM_DATA_BOUNDARY}#{NEW_LINE}".b
        data << "Content-Disposition: form-data; name=\"#{key}\"#{NEW_LINE}".b
        data << NEW_LINE.b
        data << value.to_s.b
        data << NEW_LINE.b
      end

      # encode files
      @files.each do |key, value|
        data << "--#{MULTIPART_FORM_DATA_BOUNDARY}#{NEW_LINE}".b
        data << "Content-Disposition: form-data; name=\"#{key}\"; filename=\"#{value}\"#{NEW_LINE}".b
        data << "Content-Type: application/octet-stream#{NEW_LINE}".b
        data << NEW_LINE.b
        data << File.binread(value)
        data << NEW_LINE.b
      end

      # encode additional binary data
      @binary_data.each do |key, value|
        data << "--#{MULTIPART_FORM_DATA_BOUNDARY}#{NEW_LINE}".b
        data << "Content-Disposition: form-data; name=\"#{key}\"; filename=\"#{key}\"#{NEW_LINE}".b
        data << "Content-Type: application/octet-stream#{NEW_LINE}".b
        data << NEW_LINE.b
        data << value.to_s.b
        data << NEW_LINE.b
      end

      # final boundary
      data << "--#{MULTIPART_FORM_DATA_BOUNDARY}--#{NEW_LINE}".b

      data
    end
    private :encode_multipart_form_data

    # Start an asynchronous job.
    #
    # @return Asynchronous job ID.
    def start_async_job
      @parameters['async'] = 'True'
      perform_post
      @job_id
    end
    protected :start_async_job

    # Start an asynchronous job that requires multipart forma data.
    #
    # @return Asynchronous job ID.
    def start_async_job_multipart_form_data
      @parameters['async'] = 'True'
      perform_post_as_multipart_formdata
      @job_id
    end
    protected :start_async_job_multipart_form_data

    # Copy the results of a finished asynchronous job (number of pages and response telemetry) into this client.
    #
    # @param async_job_client The async job client that retrieved the result.
    def copy_async_job_results(async_job_client)
      @number_of_pages = async_job_client.number_of_pages
      @credits_total = async_job_client.credits_total unless async_job_client.credits_total.nil?
      @credits_remaining = async_job_client.credits_remaining unless async_job_client.credits_remaining.nil?
      @mode = async_job_client.mode unless async_job_client.mode.empty?
      @execution_mode = async_job_client.execution_mode unless async_job_client.execution_mode.empty?
    end
    protected :copy_async_job_results
  end

  # Get usage details for SelectPdf Online API.
  class UsageClient < ApiClient
    # Construct the Usage client.
    #
    # @param api_key API Key.
    # @param base_url Optional API base URL (for example https://api.example.com). Nil uses the global base URL, the SELECTPDF_API_BASE_URL environment variable or the default (https://selectpdf.com).
    def initialize(api_key, base_url = nil)
      super()
      self.api_endpoint_path = '/api2/usage/'
      @parameters['key'] = api_key
      self.api_base_url = base_url unless base_url.nil?
    end

    # Get API usage information with history if specified.
    #
    # @param get_history Get history or not.
    # @return Usage information.
    def get_usage(get_history = false)
      @headers['Accept'] = 'text/json'
      @parameters['get_history'] = 'True' if get_history

      result = perform_post
      JSON.parse(result)
    end
  end

  # PDF page size.
  class PageSize
    # Custom page size.
    CUSTOM = 'Custom'

    # A0 page size.
    A0 = 'A0'

    # A1 page size.
    A1 = 'A1'

    # A2 page size.
    A2 = 'A2'

    # A3 page size.
    A3 = 'A3'

    # A4 page size.
    A4 = 'A4'

    # A5 page size.
    A5 = 'A5'

    # A6 page size.
    A6 = 'A6'

    # A7 page size.
    A7 = 'A7'

    # A8 page size.
    A8 = 'A8'

    # Letter page size.
    LETTER = 'Letter'

    # Half Letter page size.
    HALF_LETTER = 'HalfLetter'

    # Ledger page size.
    LEDGER = 'Ledger'

    # A5 page size.
    LEGAL = 'Legal'
  end

  # PDF page orientation.
  class PageOrientation
    # Portrait page orientation.
    PORTRAIT = 'Portrait'

    # Landscape page orientation.
    LANDSCAPE = 'Landscape'
  end

  # Rendering engine used for HTML to PDF conversion.
  class RenderingEngine
    # WebKit rendering engine.
    WEBKIT = 'WebKit'

    # WebKit Restricted rendering engine.
    RESTRICTED = 'Restricted'

    # Blink rendering engine.
    BLINK = 'Blink'

    # Chromium rendering engine.
    CHROMIUM = 'Chromium'
  end

  # Protocol used for secure (HTTPS) connections.
  class SecureProtocol
    # TLS 1.1 or newer. Recommended value.
    TLS_11_OR_NEWER = 0

    # TLS 1.0 only.
    TLS10 = 1

    # SSL v3 only.
    SSL3 = 2
  end

  # The page layout to be used when the pdf document is opened in a viewer.
  class PageLayout
    # Displays one page at a time.
    SINGLE_PAGE = 0

    # Displays the pages in one column.
    ONE_COLUMN = 1

    # Displays the pages in two columns, with odd-numbered pages on the left.
    TWO_COLUMN_LEFT = 2

    # Displays the pages in two columns, with odd-numbered pages on the right.
    TWO_COLUMN_RIGHT = 3
  end

  # The PDF document's page mode.
  class PageMode
    # Neither document outline (bookmarks) nor thumbnail images are visible.
    USE_NONE = 0

    # Document outline (bookmarks) are visible.
    USE_OUTLINES = 1

    # Thumbnail images are visible.
    USE_THUMBS = 2

    # Full-screen mode, with no menu bar, window controls or any other window visible.
    FULL_SCREEN = 3

    # Optional content group panel is visible.
    USE_OC = 4

    # Document attachments are visible.
    USE_ATTACHMENTS = 5
  end

  # Alignment for page numbers.
  class PageNumbersAlignment
    # Align left.
    LEFT = 1

    # Align center.
    CENTER = 2

    # Align right.
    RIGHT = 3
  end

  # Specifies the converter startup mode.
  class StartupMode
    # The conversion starts right after the page loads.
    AUTOMATIC = 'Automatic'

    # The conversion starts only when called from JavaScript.
    MANUAL = 'Manual'
  end

  # The output text layout (for pdf to text calls).
  class TextLayout
    # The original layout of the text from the PDF document is preserved.
    ORIGINAL = 0

    # The text is produced in reading order.
    READING = 1
  end

  # The output format (for pdf to text calls).
  class OutputFormat
    # Text
    TEXT = 0

    # Html
    HTML = 1
  end

  # PDF conformance target for the generated document.
  # Tagged standards (PdfA3A) require the Blink or Chromium rendering engine.
  # When no engine is specified the API promotes the request to Chromium and reports the engine used in the X-SelectPdf-Engine response header.
  class PdfStandard
    # The complete PDF feature set. Default.
    FULL = 'Full'

    # PDF/A - long term archiving.
    PDF_A = 'PdfA'

    # PDF/A-2B - long term archiving, transparencies allowed.
    PDF_A2B = 'PdfA2B'

    # PDF/A-3A - the accessible level of PDF/A-3. Implies a tagged document and can carry a ZUGFeRD / Factur-X electronic invoice.
    PDF_A3A = 'PdfA3A'

    # PDF/A-3B - long term archiving with arbitrary embedded files. Can carry a ZUGFeRD / Factur-X electronic invoice.
    PDF_A3B = 'PdfA3B'

    # PDF/A-3U - PDF/A-3B with Unicode mapping for all text. Can carry a ZUGFeRD / Factur-X electronic invoice.
    PDF_A3U = 'PdfA3U'

    # PDF/X - graphics exchange.
    PDF_X = 'PdfX'

    # PDF/SiqQ Level A - suitable for digital signatures, external links disabled.
    PDF_SIQQ_A = 'PdfSiqQ_A'

    # PDF/SiqQ Level B - suitable for digital signatures.
    PDF_SIQQ_B = 'PdfSiqQ_B'
  end

  # The data profile of a ZUGFeRD / Factur-X hybrid electronic invoice.
  # The profile determines how much of the EN 16931 semantic model the embedded XML carries.
  class ZugferdProfile
    # MINIMUM - accounting information only. Not a complete invoice.
    MINIMUM = 'Minimum'

    # BASIC WL - header and footer data without invoice lines. Not a complete invoice.
    BASIC_WL = 'Basic_WL'

    # BASIC - a subset of EN 16931 covering simple invoices, with lines.
    BASIC = 'Basic'

    # EN 16931 (formerly COMFORT) - the full European semantic standard.
    EN16931 = 'En16931'

    # EXTENDED - EN 16931 plus additional business terms.
    EXTENDED = 'Extended'

    # XRECHNUNG - the German public-sector reference profile. The embedded file is named xrechnung.xml instead of factur-x.xml.
    XRECHNUNG = 'XRechnung'
  end

  # How the embedded invoice XML relates to the visible invoice page.
  # When not set, the API derives this from the profile: Alternative for Minimum and Basic_WL, Data for the rest.
  # Minimum and Basic_WL combined with Data are rejected, because those profiles do not carry a complete invoice.
  class ZugferdRelationship
    # The XML and the visible page carry exactly the same invoice content.
    # Mandatory in Germany for the Basic, En16931, Extended and XRechnung profiles.
    DATA = 'Data'

    # The visible page carries more than the XML does - always the case for the Minimum and Basic_WL profiles - or the page was generated from the XML.
    ALTERNATIVE = 'Alternative'

    # The XML is the source the visible page was produced from.
    SOURCE = 'Source'

    # The XML supplements the visible page.
    SUPPLEMENT = 'Supplement'
  end

  # The metadata schema used to identify a hybrid invoice inside the PDF.
  class ZugferdSchema
    # Factur-X 1.0 / ZUGFeRD 2.x - the current schema. Default.
    FACTUR_X_10 = 'FacturX10'

    # ZUGFeRD 2.0 - the legacy schema, deprecated but still accepted. Use only for recipients that explicitly require it.
    ZUGFERD_20 = 'Zugferd20'
  end

  # Html To Pdf Conversion with SelectPdf Online API.
  #
  # Code sample:
  #
  #  require 'selectpdf'
  #
  #  $stdout.sync = true
  #  
  #  print "This is SelectPdf-#{SelectPdf::CLIENT_VERSION}\n"
  #  
  #  url = 'https://selectpdf.com'
  #  local_file = 'Test.pdf'
  #  api_key = 'Your API key here'
  #  
  #  begin
  #    client = SelectPdf::HtmlToPdfClient.new(api_key)
  #  
  #    # set parameters - see full list at https://selectpdf.com/html-to-pdf-api/
  #  
  #    client.page_size = SelectPdf::PageSize::A4 # PDF page size
  #    client.page_orientation = SelectPdf::PageOrientation::PORTRAIT # PDF page orientation
  #    client.margins = 0 # PDF page margins
  #    client.rendering_engine = SelectPdf::RenderingEngine::WEBKIT # rendering engine
  #    client.conversion_delay = 1 # conversion delay
  #    client.navigation_timeout = 30 # navigation timeout
  #    client.page_numbers = false # page numbers
  #    client.page_breaks_enhanced_algorithm = true # enhanced page break algorithm
  #  
  #    # additional properties
  #  
  #    # client.use_css_print = true # enable CSS media print
  #    # client.disable_javascript = true # disable javascript
  #    # client.disable_internal_links = true # disable internal links
  #    # client.disable_external_links = true # disable external links
  #    # client.keep_images_together = true # keep images together
  #    # client.scale_images = true # scale images to create smaller pdfs
  #    # client.single_page_pdf = true # generate a single page PDF
  #    # client.user_password = 'password' # secure the PDF with a password
  #  
  #    # generate automatic bookmarks
  #  
  #    # client.pdf_bookmarks_selectors = 'H1, H2' # create outlines (bookmarks) for the specified elements
  #    # client.viewer_page_mode = SelectPdf::PageMode::USE_OUTLINES # display outlines (bookmarks) in viewer
  #  
  #    print "Starting conversion ...\n"
  #  
  #    # convert url to file
  #    client.convert_url_to_file(url, local_file)
  #  
  #    # convert url to memory
  #    # pdf = client.convert_url(url)
  #  
  #    # convert html string to file
  #    # client.convert_html_string_to_file('This is some <b>html</b>.', local_file)
  #  
  #    # convert html string to memory
  #    # pdf = client.convert_html_string('This is some <b>html</b>.')
  #  
  #    print "Finished! Number of pages: #{client.number_of_pages}.\n"
  #  
  #    # get API usage
  #    usage_client = SelectPdf::UsageClient.new(api_key)
  #    usage = usage_client.get_usage(false)
  #    print("Usage: #{usage}\n")
  #    print('Conversions remained this month: ', usage['available'], "\n")
  #  rescue SelectPdf::ApiException => e
  #    print("An error occurred: #{e}")
  #  end
  class HtmlToPdfClient < ApiClient
    # Names of the parameters the demo endpoint clamped on the most recent conversion (e.g. ["max_load_time", "engine"]),
    # parsed from the X-SelectPdf-Demo-Clamped response header.
    # Empty array if nothing was clamped or for non-demo responses. "Clamped" means the value was modified (capped, force-set), not discarded.
    attr_reader :clamped_fields

    # Names of the parameters the demo endpoint silently dropped on the most recent conversion (e.g. ["auth_username", "cookies"]),
    # parsed from the X-SelectPdf-Demo-Dropped response header.
    # The demo endpoint refuses to honor a small set of fields for safety reasons - auth credentials, cookies, raw_parameters, pdf_name, async.
    # Empty array if nothing was dropped or for non-demo responses. Clamped = value modified, dropped = value thrown away.
    attr_reader :dropped_fields

    # Construct the Html To Pdf Client.
    #
    # Pass a paid API key for production use. Pass nil, empty string, or "demo" (case-insensitive) to use the keyless demo endpoint -
    # output is watermarked and capped at 5 pages, but no signup is required.
    #
    # @param api_key API Key. Defaults to nil, which selects demo mode. Pass a real key for full unwatermarked output.
    # @param base_url Optional API base URL (for example https://api.example.com). Nil uses the global base URL, the SELECTPDF_API_BASE_URL environment variable or the default (https://selectpdf.com).
    def initialize(api_key = nil, base_url = nil)
      super()

      @clamped_fields = []
      @dropped_fields = []

      @demo_mode = api_key.nil? || api_key.empty? || api_key.strip.casecmp('demo').zero?

      if @demo_mode
        # Demo is keyless - the key parameter is not sent.
        self.api_endpoint_path = '/api2/convert/demo/'
      else
        self.api_endpoint_path = '/api2/convert/'
        @parameters['key'] = api_key
      end

      self.api_base_url = base_url unless base_url.nil?
    end

    # True if the client was constructed for the keyless demo endpoint (api_key was nil, empty, or "demo").
    # Set at construction time and stable for the lifetime of the client. Changing api_endpoint does NOT change this flag.
    #
    # @return True if the client is in demo mode.
    def demo_mode?
      @demo_mode
    end

    # True if the most recent response was tagged X-SelectPdf-Mode: demo (i.e. the request actually landed on a demo endpoint).
    #
    # @return True if the last response came from the demo endpoint.
    def demo_response?
      !@mode.nil? && @mode.casecmp('demo').zero?
    end

    # True if the most recent response had any clamped fields.
    #
    # @return True if any field was clamped.
    def was_clamped?
      !@clamped_fields.nil? && !@clamped_fields.empty?
    end

    # True if the most recent response reported any dropped fields.
    #
    # @return True if any field was dropped.
    def was_any_field_dropped?
      !@dropped_fields.nil? && !@dropped_fields.empty?
    end

    # Capture demo-specific response headers (the demo-clamped fields list and the demo-dropped fields list).
    #
    # @param response HTTP response.
    def on_response_headers_received(response)
      @clamped_fields = split_fields(response['X-SelectPdf-Demo-Clamped'])
      @dropped_fields = split_fields(response['X-SelectPdf-Demo-Dropped'])
    end
    protected :on_response_headers_received

    # Split a comma separated header value.
    def split_fields(raw)
      return [] if raw.nil? || raw.empty?

      raw.split(',', -1).map(&:strip)
    end
    private :split_fields

    # Raise DemoUnsupportedException for asynchronous calls in demo mode (the demo endpoint is synchronous only).
    def ensure_async_supported
      raise DemoUnsupportedException.new(0, 'async') if @demo_mode
    end
    private :ensure_async_supported

    # Convert the specified url to PDF.
    # SelectPdf online API can convert http:// and https:// publicly available urls.
    #
    # @param url Address of the web page being converted.
    # @return The resulted pdf.
    def convert_url(url)
      if !url.downcase.start_with?('http://') && !url.downcase.start_with?('https://')
        raise ApiException.new('The supported protocols for the converted webpage are http:// and https://.'), 'The supported protocols for the converted webpage are http:// and https://.'
      end

      if url.downcase.start_with?('http://localhost')
        raise ApiException.new('Cannot convert local urls. SelectPdf online API can only convert publicly available urls.'), 'Cannot convert local urls. SelectPdf online API can only convert publicly available urls.'
      end

      @parameters['url'] = url
      @parameters.delete('html')
      @parameters.delete('base_url')
      @parameters['async'] = 'False'

      perform_post
    end

    # Convert the specified url to PDF and writes the resulted PDF to an output stream. 
    # SelectPdf online API can convert http:// and https:// publicly available urls.
    #
    # @param url Address of the web page being converted.
    # @param stream The output stream where the resulted PDF will be written.
    def convert_url_to_stream(url, stream)
      if !url.downcase.start_with?('http://') && !url.downcase.start_with?('https://')
        raise ApiException.new('The supported protocols for the converted webpage are http:// and https://.'), 'The supported protocols for the converted webpage are http:// and https://.'
      end

      if url.downcase.start_with?('http://localhost')
        raise ApiException.new('Cannot convert local urls. SelectPdf online API can only convert publicly available urls.'), 'Cannot convert local urls. SelectPdf online API can only convert publicly available urls.'
      end

      @parameters['url'] = url
      @parameters.delete('html')
      @parameters.delete('base_url')
      @parameters['async'] = 'False'

      perform_post(stream)
    end

    # Convert the specified url to PDF and writes the resulted PDF to a local file.
    # SelectPdf online API can convert http:// and https:// publicly available urls.
    #
    # @param url Address of the web page being converted.
    # @param file_path Local file including path if necessary.
    def convert_url_to_file(url, file_path)
      if !url.downcase.start_with?('http://') && !url.downcase.start_with?('https://')
        raise ApiException.new('The supported protocols for the converted webpage are http:// and https://.'), 'The supported protocols for the converted webpage are http:// and https://.'
      end

      if url.downcase.start_with?('http://localhost')
        raise ApiException.new('Cannot convert local urls. SelectPdf online API can only convert publicly available urls.'), 'Cannot convert local urls. SelectPdf online API can only convert publicly available urls.'
      end

      @parameters['url'] = url
      @parameters.delete('html')
      @parameters.delete('base_url')
      @parameters['async'] = 'False'

      begin
        File.open(file_path, 'wb') do |file|
          perform_post(file)
        end
      rescue ApiException
        FileUtils.rm(file_path) if File.exist?(file_path)
        raise
      end
    end

    # Convert the specified url to PDF using an asynchronous call.
    # SelectPdf online API can convert http:// and https:// publicly available urls.
    #
    # @param url Address of the web page being converted.
    # @return The resulted pdf.
    # Raises DemoUnsupportedException in demo mode (the demo endpoint does not run asynchronous jobs).
    def convert_url_async(url)
      ensure_async_supported

      if !url.downcase.start_with?('http://') && !url.downcase.start_with?('https://')
        raise ApiException.new('The supported protocols for the converted webpage are http:// and https://.'), 'The supported protocols for the converted webpage are http:// and https://.'
      end

      if url.downcase.start_with?('http://localhost')
        raise ApiException.new('Cannot convert local urls. SelectPdf online API can only convert publicly available urls.'), 'Cannot convert local urls. SelectPdf online API can only convert publicly available urls.'
      end

      @parameters['url'] = url
      @parameters.delete('html')
      @parameters.delete('base_url')

      job_id = start_async_job

      if job_id.nil? || job_id.empty?
        raise ApiException.new('An error occurred launching the asynchronous call.'), 'An error occurred launching the asynchronous call.'
      end

      no_pings = 0

      while no_pings < @async_calls_max_pings
        no_pings += 1

        # sleep for a few seconds before next ping
        sleep(@async_calls_ping_interval)

        async_job_client = AsyncJobClient.new(@parameters['key'], @job_id)
        async_job_client.api_endpoint = @api_async_endpoint

        result = async_job_client.result

        next if result.nil?

        copy_async_job_results(async_job_client)
        return result
      end

      raise ApiException.new('Asynchronous call did not finish in expected timeframe.'), 'Asynchronous call did not finish in expected timeframe.'
    end

    # Convert the specified url to PDF using an asynchronous call and writes the resulted PDF to an output stream.
    # SelectPdf online API can convert http:// and https:// publicly available urls.
    #
    # @param url Address of the web page being converted.
    # @param stream The output stream where the resulted PDF will be written.
    def convert_url_to_stream_async(url, stream)
      result = convert_url_async(url)
      stream.write(result)
    end

    # Convert the specified url to PDF using an asynchronous call and writes the resulted PDF to a local file. 
    # SelectPdf online API can convert http:// and https:// publicly available urls.
    #
    # @param url Address of the web page being converted.
    # @param file_path Local file including path if necessary.
    def convert_url_to_file_async(url, file_path)
      result = convert_url_async(url)
      File.open(file_path, 'wb') do |file|
        file.write(result)
      end
    rescue ApiException
      FileUtils.rm(file_path) if File.exist?(file_path)
      raise
    end

    # Convert the specified HTML string to PDF. Use a base url to resolve relative paths to resources.
    #
    # @param html_string HTML string with the content being converted.
    # @param base_url Base url used to resolve relative paths to resources (css, images, javascript, etc). Must be a http:// or https:// publicly available url.
    def convert_html_string_with_base_url(html_string, base_url)
      @parameters.delete('url')
      @parameters['async'] = 'False'
      @parameters['html'] = html_string
      @parameters['base_url'] = base_url unless base_url.nil? || base_url.empty?

      perform_post
    end

    # Convert the specified HTML string to PDF and writes the resulted PDF to an output stream. Use a base url to resolve relative paths to resources.
    #
    # @param html_string HTML string with the content being converted.
    # @param base_url Base url used to resolve relative paths to resources (css, images, javascript, etc). Must be a http:// or https:// publicly available url.
    # @param stream The output stream where the resulted PDF will be written.
    def convert_html_string_to_stream_with_base_url(html_string, base_url, stream)
      @parameters.delete('url')
      @parameters['async'] = 'False'
      @parameters['html'] = html_string
      @parameters['base_url'] = base_url unless base_url.nil? || base_url.empty?

      perform_post(stream)
    end

    # Convert the specified HTML string to PDF and writes the resulted PDF to a local file. Use a base url to resolve relative paths to resources.
    #
    # @param html_string HTML string with the content being converted.
    # @param base_url Base url used to resolve relative paths to resources (css, images, javascript, etc). Must be a http:// or https:// publicly available url.
    # @param file_path Local file including path if necessary.
    def convert_html_string_with_base_url_to_file(html_string, base_url, file_path)
      @parameters.delete('url')
      @parameters['async'] = 'False'
      @parameters['html'] = html_string
      @parameters['base_url'] = base_url unless base_url.nil? || base_url.empty?

      begin
        File.open(file_path, 'wb') do |file|
          perform_post(file)
        end
      rescue ApiException
        FileUtils.rm(file_path) if File.exist?(file_path)
        raise
      end
    end

    # Convert the specified HTML string to PDF with an asynchronous call. Use a base url to resolve relative paths to resources.
    #
    # @param html_string HTML string with the content being converted.
    # @param base_url Base url used to resolve relative paths to resources (css, images, javascript, etc). Must be a http:// or https:// publicly available url.
    # Raises DemoUnsupportedException in demo mode (the demo endpoint does not run asynchronous jobs).
    def convert_html_string_with_base_url_async(html_string, base_url)
      ensure_async_supported

      @parameters.delete('url')
      @parameters['html'] = html_string
      @parameters['base_url'] = base_url unless base_url.nil? || base_url.empty?

      job_id = start_async_job

      if job_id.nil? || job_id.empty?
        raise ApiException.new('An error occurred launching the asynchronous call.'), 'An error occurred launching the asynchronous call.'
      end

      no_pings = 0

      while no_pings < @async_calls_max_pings
        no_pings += 1

        # sleep for a few seconds before next ping
        sleep(@async_calls_ping_interval)

        async_job_client = AsyncJobClient.new(@parameters['key'], @job_id)
        async_job_client.api_endpoint = @api_async_endpoint

        result = async_job_client.result

        next if result.nil?

        copy_async_job_results(async_job_client)
        return result
      end

      raise ApiException.new('Asynchronous call did not finish in expected timeframe.'), 'Asynchronous call did not finish in expected timeframe.'
    end

    # Convert the specified HTML string to PDF with an asynchronous call and writes the resulted PDF to an output stream. Use a base url to resolve relative paths to resources.
    #
    # @param html_string HTML string with the content being converted.
    # @param base_url Base url used to resolve relative paths to resources (css, images, javascript, etc). Must be a http:// or https:// publicly available url.
    # @param stream The output stream where the resulted PDF will be written.
    def convert_html_string_to_stream_with_base_url_async(html_string, base_url, stream)
      result = convert_html_string_with_base_url_async(html_string, base_url)
      stream.write(result)
    end

    # Convert the specified HTML string to PDF with an asynchronous call and writes the resulted PDF to a local file. Use a base url to resolve relative paths to resources.
    #
    # @param html_string HTML string with the content being converted.
    # @param base_url Base url used to resolve relative paths to resources (css, images, javascript, etc). Must be a http:// or https:// publicly available url.
    # @param file_path Local file including path if necessary.
    def convert_html_string_with_base_url_to_file_async(html_string, base_url, file_path)
      result = convert_html_string_with_base_url_async(html_string, base_url)
      File.open(file_path, 'wb') do |file|
        file.write(result)
      end
    rescue ApiException
      FileUtils.rm(file_path) if File.exist?(file_path)
      raise
    end

    # Convert the specified HTML string to PDF.
    #
    # @param html_string HTML string with the content being converted.
    def convert_html_string(html_string)
      convert_html_string_with_base_url(html_string, nil)
    end

    # Convert the specified HTML string to PDF and writes the resulted PDF to an output stream.
    #
    # @param html_string HTML string with the content being converted.
    # @param stream The output stream where the resulted PDF will be written.
    def convert_html_string_to_stream(html_string, stream)
      convert_html_string_to_stream_with_base_url(html_string, nil, stream)
    end

    # Convert the specified HTML string to PDF and writes the resulted PDF to a local file.
    #
    # @param html_string HTML string with the content being converted.
    # @param file_path Local file including path if necessary.
    def convert_html_string_to_file(html_string, file_path)
      convert_html_string_with_base_url_to_file(html_string, nil, file_path)
    end

    # Convert the specified HTML string to PDF with an asynchronous call.
    #
    # @param html_string HTML string with the content being converted.
    def convert_html_string_async(html_string)
      convert_html_string_with_base_url_async(html_string, nil)
    end

    # Convert the specified HTML string to PDF with an asynchronous call and writes the resulted PDF to an output stream.
    #
    # @param html_string HTML string with the content being converted.
    # @param stream The output stream where the resulted PDF will be written.
    def convert_html_string_to_stream_async(html_string, stream)
      convert_html_string_to_stream_with_base_url_async(html_string, nil, stream)
    end

    # Convert the specified HTML string to PDF with an asynchronous call and writes the resulted PDF to a local file.
    #
    # @param html_string HTML string with the content being converted.
    # @param file_path Local file including path if necessary.
    def convert_html_string_to_file_async(html_string, file_path)
      convert_html_string_with_base_url_to_file_async(html_string, nil, file_path)
    end

    # Set PDF page size. Default value is A4.
    # If page size is set to Custom, use setPageWidth and setPageHeight methods to set the custom width/height of the PDF pages.
    #
    # @param page_size PDF page size. Possible values: Custom, A0, A1, A2, A3, A4, A5, A6, A7, A8, Letter, HalfLetter, Ledger, Legal. Use constants from SelectPdf::PageSize class.
    def page_size=(page_size)
      unless /(?i)^(Custom|A0|A1|A2|A3|A4|A5|A6|A7|A8|Letter|HalfLetter|Ledger|Legal)$/.match(page_size)
        raise ApiException.new('Allowed values for Page Size: Custom, A0, A1, A2, A3, A4, A5, A6, A7, A8, Letter, HalfLetter, Ledger, Legal.'), 'Allowed values for Page Size: Custom, A0, A1, A2, A3, A4, A5, A6, A7, A8, Letter, HalfLetter, Ledger, Legal.'
      end

      @parameters['page_size'] = page_size
    end

    # Set PDF page width in points. Default value is 595pt (A4 page width in points). 1pt = 1/72 inch.
    # This is taken into account only if page size is set to SelectPdf::PageSize::CUSTOM using page_size property.
    #
    # @param page_width Page width in points.
    def page_width=(page_width)
      @parameters['page_width'] = page_width
    end

    # Set PDF page height in points. Default value is 842pt (A4 page height in points). 1pt = 1/72 inch.
    # This is taken into account only if page size is set to SelectPdf::PageSize::CUSTOM using page_size property.
    #
    # @param page_height Page height in points.
    def page_height=(page_height)
      @parameters['page_height'] = page_height
    end

    # Set PDF page orientation. Default value is Portrait.
    #
    # @param page_orientation PDF page orientation. Possible values: Portrait, Landscape. Use constants from SelectPdf::PageOrientation class.
    def page_orientation=(page_orientation)
      unless /(?i)^(Portrait|Landscape)$/.match(page_orientation)
        raise ApiException.new('Allowed values for Page Orientation: Portrait, Landscape.'), 'Allowed values for Page Orientation: Portrait, Landscape.'
      end

      @parameters['page_orientation'] = page_orientation
    end

    # Set top margin of the PDF pages. Default value is 5pt.
    #
    # @param margin_top Margin value in points. 1pt = 1/72 inch.
    def margin_top=(margin_top)
      @parameters['margin_top'] = margin_top
    end

    # Set right margin of the PDF pages. Default value is 5pt.
    #
    # @param margin_right Margin value in points. 1pt = 1/72 inch.
    def margin_right=(margin_right)
      @parameters['margin_right'] = margin_right
    end

    # Set bottom margin of the PDF pages. Default value is 5pt.
    #
    # @param margin_bottom Margin value in points. 1pt = 1/72 inch.
    def margin_bottom=(margin_bottom)
      @parameters['margin_bottom'] = margin_bottom
    end

    # Set left margin of the PDF pages. Default value is 5pt.
    #
    # @param margin_left Margin value in points. 1pt = 1/72 inch.
    def margin_left=(margin_left)
      @parameters['margin_left'] = margin_left
    end

    # Set all margins of the PDF pages to the same value. Default value is 5pt.
    #
    # @param margin Margin value in points. 1pt = 1/72 inch.
    def margins=(margin)
      @parameters['margin_top'] = margin
      @parameters['margin_right'] = margin
      @parameters['margin_bottom'] = margin
      @parameters['margin_left'] = margin
    end

    # Specify the name of the pdf document that will be created. The default value is Document.pdf.
    #
    # @param pdf_name Name of the generated PDF document.
    def pdf_name=(pdf_name)
      @parameters['pdf_name'] = pdf_name
    end

    # Set the rendering engine used for the HTML to PDF conversion. Default value is WebKit.
    #
    # @param rendering_engine HTML rendering engine. Possible values: WebKit, Restricted, Blink, Chromium. Use constants from SelectPdf::RenderingEngine class.
    def rendering_engine=(rendering_engine)
      unless /(?i)^(WebKit|Restricted|Blink|Chromium)$/.match(rendering_engine)
        raise ApiException.new('Allowed values for Rendering Engine: WebKit, Restricted, Blink, Chromium.'), 'Allowed values for Rendering Engine: WebKit, Restricted, Blink, Chromium.'
      end

      @parameters['engine'] = rendering_engine
    end

    # Produce a tagged, accessible PDF: a logical structure tree covering headings, paragraphs, lists, tables,
    # figures with alternate text, links and reading order. The default value is False.
    #
    # Requires the Blink or Chromium rendering engine - the WebKit engines cannot produce a structure tree.
    # If no engine is set, the API promotes the request to Chromium and reports it in the X-SelectPdf-Engine response header.
    # Setting an explicit WebKit engine together with tagged output is rejected by the API.
    # A tagged document also needs a title, so set doc_title - the converter falls back to the HTML document title when it is not set.
    #
    # @param tagged Produce a tagged, accessible PDF or not.
    def tagged=(tagged)
      @parameters['tagged'] = tagged
    end

    # Set the PDF conformance target - PDF/A for archiving, PDF/X for graphics exchange, PDF/SiqQ for digital signatures. The default value is Full.
    #
    # PdfA3A is the accessible level of PDF/A-3: it implies a tagged document, so it carries the same rendering-engine requirement as tagged.
    #
    # @param pdf_standard PDF conformance target. Possible values: Full, PdfA, PdfA2B, PdfA3A, PdfA3B, PdfA3U, PdfX, PdfSiqQ_A, PdfSiqQ_B.
    # Use constants from SelectPdf::PdfStandard class.
    def pdf_standard=(pdf_standard)
      unless /(?i)^(Full|PdfA|PdfA2B|PdfA3A|PdfA3B|PdfA3U|PdfX|PdfSiqQ_A|PdfSiqQ_B)$/.match(pdf_standard)
        raise ApiException.new('Allowed values for Pdf Standard: Full, PdfA, PdfA2B, PdfA3A, PdfA3B, PdfA3U, PdfX, PdfSiqQ_A, PdfSiqQ_B.'),
              'Allowed values for Pdf Standard: Full, PdfA, PdfA2B, PdfA3A, PdfA3B, PdfA3U, PdfX, PdfSiqQ_A, PdfSiqQ_B.'
      end

      @parameters['pdf_standard'] = pdf_standard
    end

    # Set the natural language of the document, for example "en-US" or "de-DE".
    # Written as the PDF /Lang entry and onto tagged structure elements. The default value is "en-US".
    #
    # @param doc_language Language tag, for example "en-US".
    def doc_language=(doc_language)
      @parameters['doc_language'] = doc_language
    end

    # Set PDF user password.
    # Not available in demo mode: raises DemoUnsupportedException if the client was constructed without an API key.
    #
    # @param user_password PDF user password.
    def user_password=(user_password)
      raise DemoUnsupportedException.new(0, 'user_password') if @demo_mode && !(user_password.nil? || user_password.empty?)

      @parameters['user_password'] = user_password
    end

    # Set PDF owner password.
    # Not available in demo mode: raises DemoUnsupportedException if the client was constructed without an API key.
    #
    # @param owner_password PDF owner password.
    def owner_password=(owner_password)
      raise DemoUnsupportedException.new(0, 'owner_password') if @demo_mode && !(owner_password.nil? || owner_password.empty?)

      @parameters['owner_password'] = owner_password
    end

    # Set the width used by the converter's internal browser window in pixels. The default value is 1024px.
    #
    # @param web_page_width Browser window width in pixels.
    def web_page_width=(web_page_width)
      @parameters['web_page_width'] = web_page_width
    end

    # Set the height used by the converter's internal browser window in pixels.
    # The default value is 0px and it means that the page height is automatically calculated by the converter.
    #
    # @param web_page_height Browser window height in pixels. Set it to 0px to automatically calculate page height.
    def web_page_height=(web_page_height)
      @parameters['web_page_height'] = web_page_height
    end

    # Leave out the content below the web page height (set with web_page_height) instead of letting the page flow onto further pages.
    #
    # When not set, each rendering engine keeps its own behavior: WebKit and WebKit Restricted leave the content out whenever a web page height is set,
    # Blink and Chromium convert the whole page. Set it to True or False to choose explicitly. It needs a non-zero web page height; with 0 there is no
    # height to fix the page at and the setting is ignored. With WebKit, a fixed size also cuts off content wider than the web page width.
    #
    # @param web_page_fixed_size True to cut the page at the web page height, False to convert the whole page.
    def web_page_fixed_size=(web_page_fixed_size)
      @parameters['web_page_fixed_size'] = web_page_fixed_size
    end

    # Introduce a delay (in seconds) before the actual conversion to allow the web page to fully load. This property is an alias for conversion_delay.
    # The default value is 1 second. Use a larger value if the web page has content that takes time to render when it is displayed in the browser.
    #
    # @param min_load_time Delay in seconds.
    def min_load_time=(min_load_time)
      @parameters['min_load_time'] = min_load_time
    end

    # Introduce a delay (in seconds) before the actual conversion to allow the web page to fully load. This method is an alias for min_load_time.
    # The default value is 1 second. Use a larger value if the web page has content that takes time to render when it is displayed in the browser.
    #
    # @param conversion_delay Delay in seconds.
    def conversion_delay=(conversion_delay)
      self.min_load_time = conversion_delay
    end

    # Set the maximum amount of time (in seconds) that the convert will wait for the page to load. This method is an alias for navigation_timeout.
    # A timeout error is displayed when this time elapses. The default value is 30 seconds. Use a larger value (up to 120 seconds allowed) for pages that take a long time to load.
    #
    # @param max_load_time Timeout in seconds.
    def max_load_time=(max_load_time)
      @parameters['max_load_time'] = max_load_time
    end

    # Set the maximum amount of time (in seconds) that the convert will wait for the page to load. This method is an alias for max_load_time.
    # A timeout error is displayed when this time elapses. The default value is 30 seconds. Use a larger value (up to 120 seconds allowed) for pages that take a long time to load.
    #
    # @param navigation_timeout Timeout in seconds.
    def navigation_timeout=(navigation_timeout)
      self.max_load_time = navigation_timeout
    end

    # Set the protocol used for secure (HTTPS) connections. Set this only if you have an older server that only works with older SSL connections.
    #
    # @param secure_protocol Secure protocol. Possible values: 0 (TLS 1.1 or newer), 1 (TLS 1.0), 2 (SSL v3 only). Use constants from SelectPdf::SecureProtocol class.
    def secure_protocol=(secure_protocol)
      unless [0, 1, 2].include?(secure_protocol)
        raise ApiException.new('Allowed values for Secure Protocol: 0 (TLS 1.1 or newer), 1 (TLS 1.0), 2 (SSL v3 only).'), 'Allowed values for Secure Protocol: 0 (TLS 1.1 or newer), 1 (TLS 1.0), 2 (SSL v3 only).'
      end

      @parameters['protocol'] = secure_protocol
    end

    # Specify if the CSS Print media type is used instead of the Screen media type. The default value is FALSE.
    #
    # @param use_css_print Use CSS Print media or not.
    def use_css_print=(use_css_print)
      @parameters['use_css_print'] = use_css_print
    end

    # Specify the background color of the PDF page in RGB html format. The default is #FFFFFF.
    #
    # @param background_color Background color in #RRGGBB format.
    def background_color=(background_color)
      unless /^#?[0-9a-fA-F]{6}$/.match(background_color)
        raise ApiException.new('Color value must be in #RRGGBB format.'), 'Color value must be in #RRGGBB format.'
      end

      @parameters['background_color'] = background_color
    end

    # Set a flag indicating if the web page background is rendered in PDF. The default value is TRUE.
    #
    # @param draw_html_background Draw the HTML background or not.
    def draw_html_background=(draw_html_background)
      @parameters['draw_html_background'] = draw_html_background
    end

    # Do not run JavaScript in web pages. The default value is False and javascript is executed.
    #
    # @param disable_javascript Disable javascript or not.
    def disable_javascript=(disable_javascript)
      @parameters['disable_javascript'] = disable_javascript
    end

    # Do not create internal links in the PDF. The default value is False and internal links are created.
    #
    # @param disable_internal_links Disable internal links or not.
    def disable_internal_links=(disable_internal_links)
      @parameters['disable_internal_links'] = disable_internal_links
    end

    # Do not create external links in the PDF. The default value is False and external links are created.
    #
    # @param disable_external_links Disable external links or not.
    def disable_external_links=(disable_external_links)
      @parameters['disable_external_links'] = disable_external_links
    end

    # Try to render the PDF even in case of the web page loading timeout. The default value is False and an exception is raised in case of web page navigation timeout.
    #
    # @param render_on_timeout Render in case of timeout or not.
    def render_on_timeout=(render_on_timeout)
      @parameters['render_on_timeout'] = render_on_timeout
    end

    # Avoid breaking images between PDF pages. The default value is False and images are split between pages if larger.
    #
    # @param keep_images_together Try to keep images on same page or not.
    def keep_images_together=(keep_images_together)
      @parameters['keep_images_together'] = keep_images_together
    end

    # Set the PDF document title.
    #
    # @param doc_title Document title.
    def doc_title=(doc_title)
      @parameters['doc_title'] = doc_title
    end

    # Set the subject of the PDF document.
    #
    # @param doc_subject Document subject.
    def doc_subject=(doc_subject)
      @parameters['doc_subject'] = doc_subject
    end

    # Set the PDF document keywords.
    #
    # @param doc_keywords Document keywords.
    def doc_keywords=(doc_keywords)
      @parameters['doc_keywords'] = doc_keywords
    end

    # Set the name of the PDF document author.
    #
    # @param doc_author Document author.
    def doc_author=(doc_author)
      @parameters['doc_author'] = doc_author
    end

    # Add the date and time when the PDF document was created to the PDF document information. The default value is False.
    #
    # @param doc_add_creation_date Add creation date to the document metadata or not.
    def doc_add_creation_date=(doc_add_creation_date)
      @parameters['doc_add_creation_date'] = doc_add_creation_date
    end

    # Set the page layout to be used when the document is opened in a PDF viewer. The default value is SelectPdf::PageLayout::ONE_COLUMN.
    #
    # @param viewer_page_layout Page layout. Possible values: 0 (Single Page), 1 (One Column), 2 (Two Column Left), 3 (Two Column Right).
    # Use constants from SelectPdf::PageLayout class.
    def viewer_page_layout=(viewer_page_layout)
      unless [0, 1, 2, 3].include?(viewer_page_layout)
        raise ApiException.new('Allowed values for Page Layout: 0 (Single Page), 1 (One Column), 2 (Two Column Left), 3 (Two Column Right).'), 'Allowed values for Page Layout: 0 (Single Page), 1 (One Column), 2 (Two Column Left), 3 (Two Column Right).'
      end

      @parameters['viewer_page_layout'] = viewer_page_layout
    end

    # Set the document page mode when the pdf document is opened in a PDF viewer. The default value is SelectPdf::PageMode::USE_NONE.
    #
    # @param viewer_page_mode Page mode. Possible values: 0 (Use None), 1 (Use Outlines), 2 (Use Thumbs), 3 (Full Screen), 4 (Use OC), 5 (Use Attachments).
    # Use constants from SelectPdf::PageMode class.
    def viewer_page_mode=(viewer_page_mode)
      unless [0, 1, 2, 3, 4, 5].include?(viewer_page_mode)
        raise ApiException.new('Allowed values for Page Mode: 0 (Use None), 1 (Use Outlines), 2 (Use Thumbs), 3 (Full Screen), 4 (Use OC), 5 (Use Attachments).'),
              'Allowed values for Page Mode: 0 (Use None), 1 (Use Outlines), 2 (Use Thumbs), 3 (Full Screen), 4 (Use OC), 5 (Use Attachments).'
      end

      @parameters['viewer_page_mode'] = viewer_page_mode
    end

    # Set a flag specifying whether to position the document's window in the center of the screen. The default value is False.
    #
    # @param viewer_center_window Center window or not.
    def viewer_center_window=(viewer_center_window)
      @parameters['viewer_center_window'] = viewer_center_window
    end

    # Set a flag specifying whether the window's title bar should display the document title taken from document information. The default value is False.
    #
    # @param viewer_display_doc_title Display title or not.
    def viewer_display_doc_title=(viewer_display_doc_title)
      @parameters['viewer_display_doc_title'] = viewer_display_doc_title
    end

    # Set a flag specifying whether to resize the document's window to fit the size of the first displayed page. The default value is False.
    #
    # @param viewer_fit_window Fit window or not.
    def viewer_fit_window=(viewer_fit_window)
      @parameters['viewer_fit_window'] = viewer_fit_window
    end

    # Set a flag specifying whether to hide the pdf viewer application's menu bar when the document is active. The default value is False.
    #
    # @param viewer_hide_menu_bar Hide menu bar or not.
    def viewer_hide_menu_bar=(viewer_hide_menu_bar)
      @parameters['viewer_hide_menu_bar'] = viewer_hide_menu_bar
    end

    # Set a flag specifying whether to hide the pdf viewer application's tool bars when the document is active. The default value is False.
    #
    # @param viewer_hide_toolbar Hide tool bars or not.
    def viewer_hide_toolbar=(viewer_hide_toolbar)
      @parameters['viewer_hide_toolbar'] = viewer_hide_toolbar
    end

    # Set a flag specifying whether to hide user interface elements in the document's window (such as scroll bars and navigation controls), leaving only the document's contents displayed.
    #
    # @param viewer_hide_window_ui Hide window UI or not.
    def viewer_hide_window_ui=(viewer_hide_window_ui)
      @parameters['viewer_hide_window_ui'] = viewer_hide_window_ui
    end

    # Control if a custom header is displayed in the generated PDF document. The default value is False.
    #
    # @param show_header Show header or not.
    def show_header=(show_header)
      @parameters['show_header'] = show_header
    end

    # The height of the pdf document header. This height is specified in points. 1 point is 1/72 inch. The default value is 50.
    #
    # @param header_height Header height.
    def header_height=(header_height)
      @parameters['header_height'] = header_height
    end

    # Set the url of the web page that is converted and rendered in the PDF document header.
    #
    # @param header_url The url of the web page that is converted and rendered in the pdf document header.
    def header_url=(header_url)
      if !header_url.downcase.start_with?('http://') && !header_url.downcase.start_with?('https://')
        raise ApiException.new('The supported protocols for the converted webpage are http:// and https://.'), 'The supported protocols for the converted webpage are http:// and https://.'
      end

      if header_url.downcase.start_with?('http://localhost')
        raise ApiException.new('Cannot convert local urls. SelectPdf online API can only convert publicly available urls.'), 'Cannot convert local urls. SelectPdf online API can only convert publicly available urls.'
      end

      @parameters['header_url'] = header_url
    end

    # Set the raw html that is converted and rendered in the pdf document header.
    #
    # @param header_html The raw html that is converted and rendered in the pdf document header.
    def header_html=(header_html)
      @parameters['header_html'] = header_html
    end

    # Set an optional base url parameter can be used together with the header HTML to resolve relative paths from the html string.
    #
    # @param header_base_url Header base url.
    def header_base_url=(header_base_url)
      if !header_base_url.downcase.start_with?('http://') && !header_base_url.downcase.start_with?('https://')
        raise ApiException.new('The supported protocols for the converted webpage are http:// and https://.'), 'The supported protocols for the converted webpage are http:// and https://.'
      end

      if header_base_url.downcase.start_with?('http://localhost')
        raise ApiException.new('Cannot convert local urls. SelectPdf online API can only convert publicly available urls.'), 'Cannot convert local urls. SelectPdf online API can only convert publicly available urls.'
      end

      @parameters['header_base_url'] = header_base_url
    end

    # Control the visibility of the header on the first page of the generated pdf document. The default value is True.
    #
    # @param header_display_on_first_page Display header on the first page or not.
    def header_display_on_first_page=(header_display_on_first_page)
      @parameters['header_display_on_first_page'] = header_display_on_first_page
    end

    # Control the visibility of the header on the odd numbered pages of the generated pdf document. The default value is True.
    #
    # @param header_display_on_odd_pages Display header on odd pages or not.
    def header_display_on_odd_pages=(header_display_on_odd_pages)
      @parameters['header_display_on_odd_pages'] = header_display_on_odd_pages
    end

    # Control the visibility of the header on the even numbered pages of the generated pdf document. The default value is True.
    #
    # @param header_display_on_even_pages Display header on even pages or not.
    def header_display_on_even_pages=(header_display_on_even_pages)
      @parameters['header_display_on_even_pages'] = header_display_on_even_pages
    end

    # Set the width in pixels used by the converter's internal browser window during the conversion of the header content. The default value is 1024px.
    #
    # @param header_web_page_width Browser window width in pixels.
    def header_web_page_width=(header_web_page_width)
      @parameters['header_web_page_width'] = header_web_page_width
    end

    # Set the height in pixels used by the converter's internal browser window during the conversion of the header content.
    # The default value is 0px and it means that the page height is automatically calculated by the converter.
    #
    # @param header_web_page_height Browser window height in pixels. Set it to 0px to automatically calculate page height.
    def header_web_page_height=(header_web_page_height)
      @parameters['header_web_page_height'] = header_web_page_height
    end

    # Control if a custom footer is displayed in the generated PDF document. The default value is False.
    #
    # @param show_footer Show footer or not.
    def show_footer=(show_footer)
      @parameters['show_footer'] = show_footer
    end

    # The height of the pdf document footer. This height is specified in points. 1 point is 1/72 inch. The default value is 50.
    #
    # @param footer_height Footer height.
    def footer_height=(footer_height)
      @parameters['footer_height'] = footer_height
    end

    # Set the url of the web page that is converted and rendered in the PDF document footer.
    #
    # @param footer_url The url of the web page that is converted and rendered in the pdf document footer.
    def footer_url=(footer_url)
      if !footer_url.downcase.start_with?('http://') && !footer_url.downcase.start_with?('https://')
        raise ApiException.new('The supported protocols for the converted webpage are http:// and https://.'), 'The supported protocols for the converted webpage are http:// and https://.'
      end

      if footer_url.downcase.start_with?('http://localhost')
        raise ApiException.new('Cannot convert local urls. SelectPdf online API can only convert publicly available urls.'), 'Cannot convert local urls. SelectPdf online API can only convert publicly available urls.'
      end

      @parameters['footer_url'] = footer_url
    end

    # Set the raw html that is converted and rendered in the pdf document footer.
    #
    # @param footer_html The raw html that is converted and rendered in the pdf document footer.
    def footer_html=(footer_html)
      @parameters['footer_html'] = footer_html
    end

    # Set an optional base url parameter can be used together with the footer HTML to resolve relative paths from the html string.
    #
    # @param footer_base_url Footer base url.
    def footer_base_url=(footer_base_url)
      if !footer_base_url.downcase.start_with?('http://') && !footer_base_url.downcase.start_with?('https://')
        raise ApiException.new('The supported protocols for the converted webpage are http:// and https://.'), 'The supported protocols for the converted webpage are http:// and https://.'
      end

      if footer_base_url.downcase.start_with?('http://localhost')
        raise ApiException.new('Cannot convert local urls. SelectPdf online API can only convert publicly available urls.'), 'Cannot convert local urls. SelectPdf online API can only convert publicly available urls.'
      end

      @parameters['footer_base_url'] = footer_base_url
    end

    # Control the visibility of the footer on the first page of the generated pdf document. The default value is True.
    #
    # @param footer_display_on_first_page Display footer on the first page or not.
    def footer_display_on_first_page=(footer_display_on_first_page)
      @parameters['footer_display_on_first_page'] = footer_display_on_first_page
    end

    # Control the visibility of the footer on the odd numbered pages of the generated pdf document. The default value is True.
    #
    # @param footer_display_on_odd_pages Display footer on odd pages or not.
    def footer_display_on_odd_pages=(footer_display_on_odd_pages)
      @parameters['footer_display_on_odd_pages'] = footer_display_on_odd_pages
    end

    # Control the visibility of the footer on the even numbered pages of the generated pdf document. The default value is True.
    #
    # @param footer_display_on_even_pages Display footer on even pages or not.
    def footer_display_on_even_pages=(footer_display_on_even_pages)
      @parameters['footer_display_on_even_pages'] = footer_display_on_even_pages
    end

    # Add a special footer on the last page of the generated pdf document only. The default value is False.
    # Use footer_url or footer_html and footer_base_url to specify the content of the last page footer.
    # Use footer_height to specify the height of the special last page footer.
    #
    # @param footer_display_on_last_page Display special footer on the last page or not.
    def footer_display_on_last_page=(footer_display_on_last_page)
      @parameters['footer_display_on_last_page'] = footer_display_on_last_page
    end

    # Set the width in pixels used by the converter's internal browser window during the conversion of the footer content. The default value is 1024px.
    #
    # @param footer_web_page_width Browser window width in pixels.
    def footer_web_page_width=(footer_web_page_width)
      @parameters['footer_web_page_width'] = footer_web_page_width
    end

    # Set the height in pixels used by the converter's internal browser window during the conversion of the footer content.
    # The default value is 0px and it means that the page height is automatically calculated by the converter.
    #
    # @param footer_web_page_height Browser window height in pixels. Set it to 0px to automatically calculate page height.
    def footer_web_page_height=(footer_web_page_height)
      @parameters['footer_web_page_height'] = footer_web_page_height
    end

    # Show page numbers. Default value is True. Page numbers will be displayed in the footer of the PDF document.
    #
    # @param page_numbers Show page numbers or not.
    def page_numbers=(page_numbers)
      @parameters['page_numbers'] = page_numbers
    end

    # Control the page number for the first page being rendered. The default value is 1.
    #
    # @param page_numbers_first First page number.
    def page_numbers_first=(page_numbers_first)
      @parameters['page_numbers_first'] = page_numbers_first
    end

    # Control the total number of pages offset in the generated pdf document. The default value is 0.
    #
    # @param page_numbers_offset Offset for the total number of pages in the generated pdf document.
    def page_numbers_offset=(page_numbers_offset)
      @parameters['page_numbers_offset'] = page_numbers_offset
    end

    # Set the text that is used to display the page numbers.
    # It can contain the placeholder \\{page_number} for the current page number and \\{total_pages} for the total number of pages.
    # The default value is "Page: \\{page_number} of \\{total_pages}".
    #
    # @param page_numbers_template Page numbers template.
    def page_numbers_template=(page_numbers_template)
      @parameters['page_numbers_template'] = page_numbers_template
    end

    # Set the font used to display the page numbers text. The default value is "Helvetica".
    #
    # @param page_numbers_font_name The font used to display the page numbers text.
    def page_numbers_font_name=(page_numbers_font_name)
      @parameters['page_numbers_font_name'] = page_numbers_font_name
    end

    # Set the size of the font used to display the page numbers. The default value is 10 points.
    #
    # @param page_numbers_font_size The size in points of the font used to display the page numbers.
    def page_numbers_font_size=(page_numbers_font_size)
      @parameters['page_numbers_font_size'] = page_numbers_font_size
    end

    # Set the alignment of the page numbers text. The default value is SelectPdf::PageNumbersAlignment::RIGHT.
    #
    # @param page_numbers_alignment The alignment of the page numbers text.
    def page_numbers_alignment=(page_numbers_alignment)
      unless [1, 2, 3].include?(page_numbers_alignment)
        raise ApiException.new('Allowed values for Page Numbers Alignment: 1 (Left), 2 (Center), 3 (Right).'),
              'Allowed values for Page Numbers Alignment: 1 (Left), 2 (Center), 3 (Right).'
      end

      @parameters['page_numbers_alignment'] = page_numbers_alignment
    end

    # Specify the color of the page numbers text in #RRGGBB html format. The default value is #333333.
    #
    # @param page_numbers_color Page numbers color.
    def page_numbers_color=(page_numbers_color)
      unless /^#?[0-9a-fA-F]{6}$/.match(page_numbers_color)
        raise ApiException.new('Color value must be in #RRGGBB format.'), 'Color value must be in #RRGGBB format.'
      end

      @parameters['page_numbers_color'] = page_numbers_color
    end

    # Specify the position in points on the vertical where the page numbers text is displayed in the footer. The default value is 10 points.
    #
    # @param page_numbers_pos_y Page numbers Y position in points.
    def page_numbers_pos_y=(page_numbers_pos_y)
      @parameters['page_numbers_pos_y'] = page_numbers_pos_y
    end

    # Generate automatic bookmarks in pdf. The elements that will be bookmarked are defined using CSS selectors.
    # For example, the selector for all the H1 elements is "H1", the selector for all the elements with the CSS class name 'myclass' is "*.myclass" and
    # the selector for the elements with the id 'myid' is "*#myid". Read more about CSS selectors <a href="http://www.w3schools.com/cssref/css_selectors.asp" target="_blank">here</a>.
    #
    # @param pdf_bookmarks_selectors CSS selectors used to identify HTML elements, comma separated.
    def pdf_bookmarks_selectors=(pdf_bookmarks_selectors)
      @parameters['pdf_bookmarks_selectors'] = pdf_bookmarks_selectors
    end

    # Exclude page elements from the conversion. The elements that will be excluded are defined using CSS selectors.
    # For example, the selector for all the H1 elements is "H1", the selector for all the elements with the CSS class name 'myclass' is "*.myclass" and
    # the selector for the elements with the id 'myid' is "*#myid". Read more about CSS selectors <a href="http://www.w3schools.com/cssref/css_selectors.asp" target="_blank">here</a>.
    #
    # @param pdf_hide_elements CSS selectors used to identify HTML elements, comma separated.
    def pdf_hide_elements=(pdf_hide_elements)
      @parameters['pdf_hide_elements'] = pdf_hide_elements
    end

    # Convert only a specific section of the web page to pdf. 
    # The section that will be converted to pdf is specified by the html element ID.
    # The element can be anything (image, table, table row, div, text, etc).
    #
    # @param pdf_show_only_element_id HTML element ID.
    def pdf_show_only_element_id=(pdf_show_only_element_id)
      @parameters['pdf_show_only_element_id'] = pdf_show_only_element_id
    end

    # Get the locations of page elements from the conversion. The elements that will have their locations retrieved are defined using CSS selectors.
    # For example, the selector for all the H1 elements is "H1", the selector for all the elements with the CSS class name 'myclass' is "*.myclass" and
    # the selector for the elements with the id 'myid' is "*#myid". Read more about CSS selectors <a href="http://www.w3schools.com/cssref/css_selectors.asp" target="_blank">here</a>.
    #
    # @param pdf_web_elements_selectors CSS selectors used to identify HTML elements, comma separated.
    def pdf_web_elements_selectors=(pdf_web_elements_selectors)
      @parameters['pdf_web_elements_selectors'] = pdf_web_elements_selectors
    end

    # Set converter startup mode. The default value is SelectPdf::StartupMode::AUTOMATIC and the conversion is started immediately.
    # By default this is set to SelectPdf::StartupMode::AUTOMATIC and the conversion is started as soon as the page loads (and conversion delay set with conversion_delay elapses).
    # If set to SelectPdf::StartupMode::MANUAL, the conversion is started only by a javascript call to SelectPdf.startConversion() from within the web page.
    #
    # @param startup_mode Converter startup mode.
    def startup_mode=(startup_mode)
      unless /(?i)^(Automatic|Manual)$/.match(startup_mode)
        raise ApiException.new('Allowed values for Startup Mode: Automatic, Manual.'), 'Allowed values for Startup Mode: Automatic, Manual.'
      end

      @parameters['startup_mode'] = startup_mode
    end

    # Internal use only.
    #
    # @param skip_decoding The default value is True.
    def skip_decoding=(skip_decoding)
      @parameters['skip_decoding'] = skip_decoding
    end

    # Set a flag indicating if the images from the page are scaled during the conversion process. The default value is False and images are not scaled.
    #
    # @param scale_images Scale images or not.
    def scale_images=(scale_images)
      @parameters['scale_images'] = scale_images
    end

    # Generate a single page PDF. The converter will automatically resize the PDF page to fit all the content in a single page.
    # The default value of this property is False and the PDF will contain several pages if the content is large.
    #
    # @param single_page_pdf Generate a single page PDF or not.
    def single_page_pdf=(single_page_pdf)
      @parameters['single_page_pdf'] = single_page_pdf
    end

    # Get or set a flag indicating if an enhanced custom page breaks algorithm is used.
    # The enhanced algorithm is a little bit slower but it will prevent the appearance of hidden text in the PDF when custom page breaks are used.
    # The default value for this property is False.
    #
    # @param page_breaks_enhanced_algorithm Enable enhanced page breaks algorithm or not.
    def page_breaks_enhanced_algorithm=(page_breaks_enhanced_algorithm)
      @parameters['page_breaks_enhanced_algorithm'] = page_breaks_enhanced_algorithm
    end

    # Set HTTP cookies for the web page being converted.
    # The demo endpoint does not send cookies; it reports the value in dropped_fields.
    #
    # @param cookies HTTP cookies that will be sent to the page being converted (a Hash of cookie names and values).
    def cookies=(cookies)
      # Serialized as name=value&name=value&..., each part percent-encoded (spaces as %20, not +), the same way the .NET client sends it.
      serialized = ''.dup
      cookies.each do |name, value|
        serialized << "#{encode_cookie_part(name)}=#{encode_cookie_part(value)}&"
      end

      @parameters['cookies_string'] = serialized
    end

    # Percent-encode a cookie name or value.
    def encode_cookie_part(part)
      URI.encode_www_form_component(part.to_s).gsub('+', '%20')
    end
    private :encode_cookie_part

    # Set the user name for HTTP Basic authentication on the web page being converted.
    # Use it together with auth_password. The demo endpoint does not send credentials; it reports the value in dropped_fields.
    #
    # @param auth_username User name for HTTP Basic authentication.
    def auth_username=(auth_username)
      @parameters['auth_username'] = auth_username
    end

    # Set the password for HTTP Basic authentication on the web page being converted.
    # Use it together with auth_username. The demo endpoint does not send credentials; it reports the value in dropped_fields.
    #
    # @param auth_password Password for HTTP Basic authentication.
    def auth_password=(auth_password)
      @parameters['auth_password'] = auth_password
    end

    # Set a custom parameter. Do not use this method unless advised by SelectPdf.
    #
    # @param parameter_name Parameter name.
    # @param parameter_value Parameter value.
    def set_custom_parameter(parameter_name, parameter_value)
      @parameters[parameter_name] = parameter_value
    end

    # Get the locations of certain web elements. This is retrieved if pdf_web_elements_selectors parameter is set and elements were found to match the selectors.
    #
    # @return List of web elements locations.
    def web_elements
      web_elements_client = WebElementsClient.new(@parameters['key'], @job_id)
      web_elements_client.api_endpoint = @api_web_elements_endpoint

      web_elements_client.web_elements
    end
  end

  # Create ZUGFeRD / Factur-X hybrid electronic invoices with SelectPdf Online API.
  #
  # A hybrid electronic invoice is one PDF/A-3 file carrying both halves of the invoice: the page a human reads,
  # and the XML a recipient's accounting system reads. This client converts a URL or an HTML string into the visible invoice
  # and embeds the XML into it as an associated file, with the metadata invoice software looks for.
  #
  # It derives from HtmlToPdfClient, so every conversion setting - page size, margins, headers, footers, rendering engine - applies here too.
  # Use the create_from_* methods rather than the inherited convert_* methods: the invoice endpoint takes a multipart request,
  # because the XML is uploaded as a file part.
  #
  # The carrier document must be PDF/A-3. The default is SelectPdf::PdfStandard::PDF_A3A, the accessible level, which the standards recommend
  # because it makes the visible invoice readable by assistive technology as well as archivable. Because PdfA3A is a tagged standard,
  # a request that does not set a rendering engine is promoted to Chromium by the API, which reports the engine used in the X-SelectPdf-Engine response header.
  #
  # There is no way to attach an invoice XML to an existing PDF you already have: the XML can only be embedded into a document created as PDF/A-3.
  #
  # Code sample:
  #
  #  require 'selectpdf'
  #
  #  api_key = 'Your API key here'
  #  invoice_html = '<html><body><h1>Invoice INV-2026-001</h1></body></html>'
  #  invoice_xml = 'factur-x.xml'
  #  local_file = 'Invoice.pdf'
  #
  #  begin
  #    client = SelectPdf::InvoiceClient.new(api_key)
  #
  #    client.invoice_xml_file = invoice_xml
  #    client.zugferd_profile = SelectPdf::ZugferdProfile::EN16931
  #    client.doc_title = 'Invoice INV-2026-001'
  #
  #    client.create_from_html_string_to_file(invoice_html, local_file)
  #
  #    print "Finished! Number of pages: #{client.number_of_pages}.\n"
  #  rescue SelectPdf::ApiException => e
  #    print("An error occurred: #{e}")
  #  end
  class InvoiceClient < HtmlToPdfClient
    # The production endpoint for hybrid electronic invoices on the default base URL.
    INVOICE_ENDPOINT = "#{DEFAULT_API_BASE_URL}/api2/invoice/"

    # Construct the Invoice Client.
    #
    # Unlike HtmlToPdfClient, this client has no demo mode - the keyless demo endpoint does not produce electronic invoices - so an API key is required.
    # Raises ApiException when no API key is supplied.
    #
    # @param api_key API Key.
    # @param base_url Optional API base URL (for example https://api.example.com). Nil uses the global base URL, the SELECTPDF_API_BASE_URL environment variable or the default (https://selectpdf.com).
    def initialize(api_key, base_url = nil)
      if api_key.nil? || api_key.empty? || api_key.strip.downcase == 'demo'
        raise ApiException.new('An API key is required to create electronic invoices. The keyless demo endpoint does not support them.'),
              'An API key is required to create electronic invoices. The keyless demo endpoint does not support them.'
      end

      super(api_key, base_url)

      self.api_endpoint_path = '/api2/invoice/'

      # The carrier has to be PDF/A-3; default to the accessible level, which the standards recommend. Overridable with pdf_standard.
      @parameters['pdf_standard'] = PdfStandard::PDF_A3A
    end

    # Set the invoice XML from a local file.
    #
    # Only the content of the file is used - the name recorded inside the PDF is the one the standard prescribes
    # ("factur-x.xml", or "xrechnung.xml" for the XRECHNUNG profile), because recipients look it up by name.
    #
    # @param invoice_xml_file Path to the local invoice XML file.
    def invoice_xml_file=(invoice_xml_file)
      @binary_data.delete('zugferd_xml')
      @files['zugferd_xml'] = invoice_xml_file
    end

    # Set the invoice XML from memory.
    #
    # @param invoice_xml The invoice XML, as a string or as raw bytes (a binary string). Text strings are sent UTF-8 encoded.
    def invoice_xml=(invoice_xml)
      data = invoice_xml.to_s
      data = data.encode('UTF-8') unless data.encoding == Encoding::BINARY || data.encoding == Encoding::UTF_8

      @files.delete('zugferd_xml')
      @binary_data['zugferd_xml'] = data.b
    end

    # Set the data profile of the invoice XML. Required.
    #
    # @param zugferd_profile The invoice data profile. Possible values: Minimum, Basic_WL, Basic, En16931, Extended, XRechnung.
    # Use constants from SelectPdf::ZugferdProfile class.
    def zugferd_profile=(zugferd_profile)
      unless /(?i)^(Minimum|Basic_WL|Basic|En16931|Extended|XRechnung)$/.match(zugferd_profile)
        raise ApiException.new('Allowed values for Zugferd Profile: Minimum, Basic_WL, Basic, En16931, Extended, XRechnung.'),
              'Allowed values for Zugferd Profile: Minimum, Basic_WL, Basic, En16931, Extended, XRechnung.'
      end

      @parameters['zugferd_profile'] = zugferd_profile
    end

    # Set how the embedded XML relates to the visible invoice page.
    #
    # Optional. When not set, the API derives it from the profile: Alternative for Minimum and Basic_WL, which do not carry a complete invoice,
    # and Data for the rest. Those two profiles combined with Data are rejected by the API.
    #
    # @param zugferd_relationship The relationship between XML and page. Possible values: Data, Alternative, Source, Supplement.
    # Use constants from SelectPdf::ZugferdRelationship class.
    def zugferd_relationship=(zugferd_relationship)
      unless /(?i)^(Data|Alternative|Source|Supplement)$/.match(zugferd_relationship)
        raise ApiException.new('Allowed values for Zugferd Relationship: Data, Alternative, Source, Supplement.'),
              'Allowed values for Zugferd Relationship: Data, Alternative, Source, Supplement.'
      end

      @parameters['zugferd_relationship'] = zugferd_relationship
    end

    # Set the metadata schema identifying the invoice. The default value is FacturX10.
    #
    # @param zugferd_schema The invoice metadata schema. Possible values: FacturX10, Zugferd20. Use constants from SelectPdf::ZugferdSchema class.
    def zugferd_schema=(zugferd_schema)
      unless /(?i)^(FacturX10|Zugferd20)$/.match(zugferd_schema)
        raise ApiException.new('Allowed values for Zugferd Schema: FacturX10, Zugferd20.'), 'Allowed values for Zugferd Schema: FacturX10, Zugferd20.'
      end

      @parameters['zugferd_schema'] = zugferd_schema
    end

    # Create a hybrid electronic invoice from the invoice page at the specified url.
    #
    # @param url Url of the invoice page.
    # @return The resulted hybrid invoice PDF.
    def create_from_url(url)
      prepare_invoice_url(url)
      @parameters['async'] = 'False'

      perform_post_as_multipart_formdata
    end

    # Create a hybrid electronic invoice from the invoice page at the specified url and write it to an output stream.
    #
    # @param url Url of the invoice page.
    # @param stream The output stream where the resulted PDF will be written.
    def create_from_url_to_stream(url, stream)
      prepare_invoice_url(url)
      @parameters['async'] = 'False'

      perform_post_as_multipart_formdata(stream)
    end

    # Create a hybrid electronic invoice from the invoice page at the specified url and write it to a local file.
    #
    # @param url Url of the invoice page.
    # @param file_path Local file including path if necessary.
    def create_from_url_to_file(url, file_path)
      write_invoice_to_file(file_path) do |file|
        create_from_url_to_stream(url, file)
      end
    end

    # Create a hybrid electronic invoice from a raw HTML string.
    #
    # @param html_string The invoice HTML.
    # @return The resulted hybrid invoice PDF.
    def create_from_html_string(html_string)
      create_from_html_string_with_base_url(html_string, nil)
    end

    # Create a hybrid electronic invoice from a raw HTML string. Use a base url to resolve relative paths to resources.
    #
    # @param html_string The invoice HTML.
    # @param base_url Base url used to resolve relative paths to resources (css, images, javascript, etc). Must be a http:// or https:// publicly available url.
    # @return The resulted hybrid invoice PDF.
    def create_from_html_string_with_base_url(html_string, base_url)
      prepare_invoice_html(html_string, base_url)
      @parameters['async'] = 'False'

      perform_post_as_multipart_formdata
    end

    # Create a hybrid electronic invoice from a raw HTML string and write it to an output stream.
    #
    # @param html_string The invoice HTML.
    # @param stream The output stream where the resulted PDF will be written.
    def create_from_html_string_to_stream(html_string, stream)
      create_from_html_string_to_stream_with_base_url(html_string, nil, stream)
    end

    # Create a hybrid electronic invoice from a raw HTML string and write it to an output stream. Use a base url to resolve relative paths to resources.
    #
    # @param html_string The invoice HTML.
    # @param base_url Base url used to resolve relative paths to resources (css, images, javascript, etc). Must be a http:// or https:// publicly available url.
    # @param stream The output stream where the resulted PDF will be written.
    def create_from_html_string_to_stream_with_base_url(html_string, base_url, stream)
      prepare_invoice_html(html_string, base_url)
      @parameters['async'] = 'False'

      perform_post_as_multipart_formdata(stream)
    end

    # Create a hybrid electronic invoice from a raw HTML string and write it to a local file.
    #
    # @param html_string The invoice HTML.
    # @param file_path Local file including path if necessary.
    def create_from_html_string_to_file(html_string, file_path)
      create_from_html_string_with_base_url_to_file(html_string, nil, file_path)
    end

    # Create a hybrid electronic invoice from a raw HTML string and write it to a local file. Use a base url to resolve relative paths to resources.
    #
    # @param html_string The invoice HTML.
    # @param base_url Base url used to resolve relative paths to resources (css, images, javascript, etc). Must be a http:// or https:// publicly available url.
    # @param file_path Local file including path if necessary.
    def create_from_html_string_with_base_url_to_file(html_string, base_url, file_path)
      write_invoice_to_file(file_path) do |file|
        create_from_html_string_to_stream_with_base_url(html_string, base_url, file)
      end
    end

    # Create a hybrid electronic invoice from the invoice page at the specified url, using an asynchronous call.
    # Recommended for long invoice pages or callers that cannot hold an HTTP connection open for the whole conversion.
    #
    # @param url Url of the invoice page.
    # @return The resulted hybrid invoice PDF.
    def create_from_url_async(url)
      prepare_invoice_url(url)
      run_invoice_async_job
    end

    # Create a hybrid electronic invoice from the invoice page at the specified url, using an asynchronous call, and write it to an output stream.
    #
    # @param url Url of the invoice page.
    # @param stream The output stream where the resulted PDF will be written.
    def create_from_url_to_stream_async(url, stream)
      result = create_from_url_async(url)
      stream.write(result)
    end

    # Create a hybrid electronic invoice from the invoice page at the specified url, using an asynchronous call, and write it to a local file.
    #
    # @param url Url of the invoice page.
    # @param file_path Local file including path if necessary.
    def create_from_url_to_file_async(url, file_path)
      result = create_from_url_async(url)
      File.open(file_path, 'wb') do |file|
        file.write(result)
      end
    end

    # Create a hybrid electronic invoice from a raw HTML string, using an asynchronous call.
    #
    # @param html_string The invoice HTML.
    # @return The resulted hybrid invoice PDF.
    def create_from_html_string_async(html_string)
      create_from_html_string_with_base_url_async(html_string, nil)
    end

    # Create a hybrid electronic invoice from a raw HTML string, using an asynchronous call. Use a base url to resolve relative paths to resources.
    #
    # @param html_string The invoice HTML.
    # @param base_url Base url used to resolve relative paths to resources (css, images, javascript, etc). Must be a http:// or https:// publicly available url.
    # @return The resulted hybrid invoice PDF.
    def create_from_html_string_with_base_url_async(html_string, base_url)
      prepare_invoice_html(html_string, base_url)
      run_invoice_async_job
    end

    # Create a hybrid electronic invoice from a raw HTML string, using an asynchronous call, and write it to an output stream.
    #
    # @param html_string The invoice HTML.
    # @param stream The output stream where the resulted PDF will be written.
    def create_from_html_string_to_stream_async(html_string, stream)
      result = create_from_html_string_async(html_string)
      stream.write(result)
    end

    # Create a hybrid electronic invoice from a raw HTML string, using an asynchronous call, and write it to a local file.
    #
    # @param html_string The invoice HTML.
    # @param file_path Local file including path if necessary.
    def create_from_html_string_to_file_async(html_string, file_path)
      result = create_from_html_string_async(html_string)
      File.open(file_path, 'wb') do |file|
        file.write(result)
      end
    end

    # Validate the url and set the url parameters.
    def prepare_invoice_url(url)
      if !url.downcase.start_with?('http://') && !url.downcase.start_with?('https://')
        raise ApiException.new('The supported protocols for the converted webpage are http:// and https://.'), 'The supported protocols for the converted webpage are http:// and https://.'
      end

      if url.downcase.start_with?('http://localhost')
        raise ApiException.new('Cannot convert local urls. SelectPdf online API can only convert publicly available urls.'), 'Cannot convert local urls. SelectPdf online API can only convert publicly available urls.'
      end

      require_invoice_xml

      @parameters['url'] = url
      @parameters.delete('html')
      @parameters.delete('base_url')
    end
    private :prepare_invoice_url

    # Set the html parameters.
    def prepare_invoice_html(html_string, base_url)
      require_invoice_xml

      @parameters.delete('url')
      @parameters['html'] = html_string

      if base_url.nil? || base_url.empty?
        @parameters.delete('base_url')
      else
        @parameters['base_url'] = base_url
      end
    end
    private :prepare_invoice_html

    # Fail here rather than spending a round trip on a request the API will reject with the same message.
    def require_invoice_xml
      unless @files.key?('zugferd_xml') || @binary_data.key?('zugferd_xml')
        raise ApiException.new('The invoice XML was not specified. Set invoice_xml_file or invoice_xml before creating the invoice.'),
              'The invoice XML was not specified. Set invoice_xml_file or invoice_xml before creating the invoice.'
      end

      profile = @parameters['zugferd_profile']
      if profile.nil? || profile.to_s.empty?
        raise ApiException.new('The invoice profile was not specified. Set zugferd_profile before creating the invoice.'),
              'The invoice profile was not specified. Set zugferd_profile before creating the invoice.'
      end
    end
    private :require_invoice_xml

    # Run the invoice request as an asynchronous job and wait for its result.
    def run_invoice_async_job
      job_id = start_async_job_multipart_form_data

      if job_id.nil? || job_id.empty?
        raise ApiException.new('An error occurred launching the asynchronous call.'), 'An error occurred launching the asynchronous call.'
      end

      no_pings = 0

      while no_pings < @async_calls_max_pings
        no_pings += 1

        # sleep for a few seconds before next ping
        sleep(@async_calls_ping_interval)

        async_job_client = AsyncJobClient.new(@parameters['key'], job_id)
        async_job_client.api_endpoint = @api_async_endpoint

        result = async_job_client.result

        next unless async_job_client.finished?

        copy_async_job_results(async_job_client)
        return result
      end

      raise ApiException.new('Asynchronous call did not finish in expected timeframe.'), 'Asynchronous call did not finish in expected timeframe.'
    end
    private :run_invoice_async_job

    # Write the result of a conversion to a local file. The file is deleted if the conversion fails.
    def write_invoice_to_file(file_path)
      File.open(file_path, 'wb') do |file|
        yield file
      end
    rescue ApiException
      FileUtils.rm(file_path) if File.exist?(file_path)
      raise
    end
    private :write_invoice_to_file
  end

  # Get the locations of certain web elements.
  # This is retrieved if pdf_web_elements_selectors parameter was set during the initial conversion call and elements were found to match the selectors.
  class WebElementsClient < ApiClient
    # Construct the web elements client.
    #
    # @param api_key API Key.
    # @param job_id Job ID.
    def initialize(api_key, job_id)
      super()
      self.api_endpoint_path = WEB_ELEMENTS_ENDPOINT_PATH
      @parameters['key'] = api_key
      @parameters['job_id'] = job_id
    end

    # Get the locations of certain web elements.
    # This is retrieved if pdf_web_elements_selectors parameter is set and elements were found to match the selectors.
    #
    # @return List of web elements locations.
    def web_elements
      @headers['Accept'] = 'text/json'

      result = perform_post
      return JSON.parse(result) unless result.nil? || result.empty?

      []
    end
  end

  # Get the result of an asynchronous call.
  class AsyncJobClient < ApiClient
    # Construct the async job client.
    #
    # @param api_key API Key.
    # @param job_id Job ID.
    def initialize(api_key, job_id)
      super()
      self.api_endpoint_path = ASYNC_ENDPOINT_PATH
      @parameters['key'] = api_key
      @parameters['job_id'] = job_id
    end

    # Get result of the asynchronous job.
    #
    # @return Byte array containing the resulted file if the job is finished. Returns nil if the job is still running. Throws an exception if an error occurred.
    def result
      result = perform_post

      # 202 Accepted - the job is still running
      return nil unless finished?

      result
    end

    # Check if the asynchronous job is finished.
    # 200 OK means the job finished successfully, 202 Accepted means the job is still running.
    # Any other status code raises an ApiException from result (the job finished with an error).
    #
    # @return True if the job finished.
    def finished?
      @last_http_code != 202
    end
  end

  # Pdf Merge with SelectPdf Online API.
  #
  # Code sample:
  #
  #  require 'selectpdf'
  #
  #  $stdout.sync = true
  #  
  #  print "This is SelectPdf-#{SelectPdf::CLIENT_VERSION}\n"
  #  
  #  test_url = 'https://selectpdf.com/demo/files/selectpdf.pdf'
  #  test_pdf = 'Input.pdf'
  #  local_file = 'Result.pdf'
  #  api_key = 'Your API key here'
  #  
  #  begin
  #    client = SelectPdf::PdfMergeClient.new(api_key)
  #  
  #    # set parameters - see full list at https://selectpdf.com/pdf-merge-api/
  #  
  #    # specify the pdf files that will be merged (order will be preserved in the final pdf)
  #    client.add_file(test_pdf) # add PDF from local file
  #    client.add_url_file(test_url) # add PDF from public url
  #    # client.add_file(test_pdf, 'pdf_password') # add PDF (that requires a password) from local file
  #    # client.add_url_file(test_url, 'pdf_password') # add PDF (that requires a password) from public url
  #  
  #    print "Starting pdf merge ...\n"
  #  
  #    # merge pdfs to local file
  #    client.save_to_file(local_file)
  #  
  #    # merge pdfs to memory
  #    # pdf = client.save
  #  
  #    print "Finished! Number of pages: #{client.number_of_pages}.\n"
  #  
  #    # get API usage
  #    usage_client = SelectPdf::UsageClient.new(api_key)
  #    usage = usage_client.get_usage(false)
  #    print("Usage: #{usage}\n")
  #    print('Conversions remained this month: ', usage['available'], "\n")
  #  rescue SelectPdf::ApiException => e
  #    print("An error occurred: #{e}")
  #  end
  class PdfMergeClient < ApiClient
    # Construct the Pdf Merge Client.
    #
    # @param api_key API Key.
    # @param base_url Optional API base URL (for example https://api.example.com). Nil uses the global base URL, the SELECTPDF_API_BASE_URL environment variable or the default (https://selectpdf.com).
    def initialize(api_key, base_url = nil)
      super()
      self.api_endpoint_path = '/api2/pdfmerge/'
      @parameters['key'] = api_key

      @file_idx = 0
      self.api_base_url = base_url unless base_url.nil?
    end

    # Add local PDF document to the list of input files.
    #
    # @param input_pdf Path to a local PDF file.
    # @param user_password User password for the PDF document (optional).
    def add_file(input_pdf, user_password = nil)
      @file_idx += 1

      @files["file_#{@file_idx}"] = input_pdf
      @parameters.delete("url_#{@file_idx}")

      if user_password.nil? || user_password.empty?
        @parameters.delete("password_#{@file_idx}")
      else
        @parameters["password_#{@file_idx}"] = user_password
      end
    end

    # Add remote PDF document to the list of input files.
    #
    # @param input_url Url of a remote PDF file.
    # @param user_password User password for the PDF document (optional).
    def add_url_file(input_url, user_password = nil)
      @file_idx += 1

      @parameters["url_#{@file_idx}"] = input_url
      @files.delete("file_#{@file_idx}")

      if user_password.nil? || user_password.empty?
        @parameters.delete("password_#{@file_idx}")
      else
        @parameters["password_#{@file_idx}"] = user_password
      end
    end

    # Merge all specified input pdfs and return the resulted PDF.
    #
    # @return Byte array containing the resulted PDF.
    def save
      @parameters['async'] = 'False'
      @parameters['files_no'] = @file_idx

      result = perform_post_as_multipart_formdata

      @file_idx = 0
      @files = {}

      result
    end

    # Merge all specified input pdfs and writes the resulted PDF to a specified stream.
    #
    # @param stream The output stream where the resulted PDF will be written.
    def save_to_stream(stream)
      result = save
      stream.write(result)
    end

    # Merge all specified input pdfs and writes the resulted PDF to a local file.
    #
    # @param file_path Local file including path if necessary.
    def save_to_file(file_path)
      result = save
      File.open(file_path, 'wb') do |file|
        file.write(result)
      end
    rescue ApiException
      FileUtils.rm(file_path) if File.exist?(file_path)
      raise
    end

    # Merge all specified input pdfs and return the resulted PDF. An asynchronous call is used.
    #
    # @return Byte array containing the resulted PDF.
    def save_async
      @parameters['files_no'] = @file_idx

      job_id = start_async_job_multipart_form_data

      if job_id.nil? || job_id.empty?
        raise ApiException.new('An error occurred launching the asynchronous call.'), 'An error occurred launching the asynchronous call.'
      end

      no_pings = 0

      while no_pings < @async_calls_max_pings
        no_pings += 1

        # sleep for a few seconds before next ping
        sleep(@async_calls_ping_interval)

        async_job_client = AsyncJobClient.new(@parameters['key'], @job_id)
        async_job_client.api_endpoint = @api_async_endpoint

        result = async_job_client.result

        next if result.nil?

        copy_async_job_results(async_job_client)
        @file_idx = 0
        @files = {}

        return result
      end

      @file_idx = 0
      @files = {}

      raise ApiException.new('Asynchronous call did not finish in expected timeframe.'), 'Asynchronous call did not finish in expected timeframe.'
    end

    # Merge all specified input pdfs and writes the resulted PDF to a specified stream. An asynchronous call is used.
    #
    # @param stream The output stream where the resulted PDF will be written.
    def save_to_stream_async(stream)
      result = save_async
      stream.write(result)
    end

    # Merge all specified input pdfs and writes the resulted PDF to a local file. An asynchronous call is used.
    #
    # @param file_path Local file including path if necessary.
    def save_to_file_async(file_path)
      result = save_async
      File.open(file_path, 'wb') do |file|
        file.write(result)
      end
    rescue ApiException
      FileUtils.rm(file_path) if File.exist?(file_path)
      raise
    end

    # Set the PDF document title.
    #
    # @param doc_title Document title.
    def doc_title=(doc_title)
      @parameters['doc_title'] = doc_title
    end

    # Set the subject of the PDF document.
    #
    # @param doc_subject Document subject.
    def doc_subject=(doc_subject)
      @parameters['doc_subject'] = doc_subject
    end

    # Set the PDF document keywords.
    #
    # @param doc_keywords Document keywords.
    def doc_keywords=(doc_keywords)
      @parameters['doc_keywords'] = doc_keywords
    end

    # Set the name of the PDF document author.
    #
    # @param doc_author Document author.
    def doc_author=(doc_author)
      @parameters['doc_author'] = doc_author
    end

    # Add the date and time when the PDF document was created to the PDF document information. The default value is False.
    #
    # @param doc_add_creation_date Add creation date to the document metadata or not.
    def doc_add_creation_date=(doc_add_creation_date)
      @parameters['doc_add_creation_date'] = doc_add_creation_date
    end

    # Set the page layout to be used when the document is opened in a PDF viewer. The default value is SelectPdf::PageLayout::ONE_COLUMN.
    #
    # @param viewer_page_layout Page layout. Possible values: 0 (Single Page), 1 (One Column), 2 (Two Column Left), 3 (Two Column Right).
    # Use constants from SelectPdf::PageLayout class.
    def viewer_page_layout=(viewer_page_layout)
      unless [0, 1, 2, 3].include?(viewer_page_layout)
        raise ApiException.new('Allowed values for Page Layout: 0 (Single Page), 1 (One Column), 2 (Two Column Left), 3 (Two Column Right).'), 'Allowed values for Page Layout: 0 (Single Page), 1 (One Column), 2 (Two Column Left), 3 (Two Column Right).'
      end

      @parameters['viewer_page_layout'] = viewer_page_layout
    end

    # Set the document page mode when the pdf document is opened in a PDF viewer. The default value is SelectPdf::PageMode::USE_NONE.
    #
    # @param viewer_page_mode Page mode. Possible values: 0 (Use None), 1 (Use Outlines), 2 (Use Thumbs), 3 (Full Screen), 4 (Use OC), 5 (Use Attachments).
    # Use constants from SelectPdf::PageMode class.
    def viewer_page_mode=(viewer_page_mode)
      unless [0, 1, 2, 3, 4, 5].include?(viewer_page_mode)
        raise ApiException.new('Allowed values for Page Mode: 0 (Use None), 1 (Use Outlines), 2 (Use Thumbs), 3 (Full Screen), 4 (Use OC), 5 (Use Attachments).'),
              'Allowed values for Page Mode: 0 (Use None), 1 (Use Outlines), 2 (Use Thumbs), 3 (Full Screen), 4 (Use OC), 5 (Use Attachments).'
      end

      @parameters['viewer_page_mode'] = viewer_page_mode
    end

    # Set a flag specifying whether to position the document's window in the center of the screen. The default value is False.
    #
    # @param viewer_center_window Center window or not.
    def viewer_center_window=(viewer_center_window)
      @parameters['viewer_center_window'] = viewer_center_window
    end

    # Set a flag specifying whether the window's title bar should display the document title taken from document information. The default value is False.
    #
    # @param viewer_display_doc_title Display title or not.
    def viewer_display_doc_title=(viewer_display_doc_title)
      @parameters['viewer_display_doc_title'] = viewer_display_doc_title
    end

    # Set a flag specifying whether to resize the document's window to fit the size of the first displayed page. The default value is False.
    #
    # @param viewer_fit_window Fit window or not.
    def viewer_fit_window=(viewer_fit_window)
      @parameters['viewer_fit_window'] = viewer_fit_window
    end

    # Set a flag specifying whether to hide the pdf viewer application's menu bar when the document is active. The default value is False.
    #
    # @param viewer_hide_menu_bar Hide menu bar or not.
    def viewer_hide_menu_bar=(viewer_hide_menu_bar)
      @parameters['viewer_hide_menu_bar'] = viewer_hide_menu_bar
    end

    # Set a flag specifying whether to hide the pdf viewer application's tool bars when the document is active. The default value is False.
    #
    # @param viewer_hide_toolbar Hide tool bars or not.
    def viewer_hide_toolbar=(viewer_hide_toolbar)
      @parameters['viewer_hide_toolbar'] = viewer_hide_toolbar
    end

    # Set a flag specifying whether to hide user interface elements in the document's window (such as scroll bars and navigation controls), leaving only the document's contents displayed.
    #
    # @param viewer_hide_window_ui Hide window UI or not.
    def viewer_hide_window_ui=(viewer_hide_window_ui)
      @parameters['viewer_hide_window_ui'] = viewer_hide_window_ui
    end

    # Set PDF user password.
    #
    # @param user_password PDF user password.
    def user_password=(user_password)
      @parameters['user_password'] = user_password
    end

    # Set PDF owner password.
    #
    # @param owner_password PDF owner password.
    def owner_password=(owner_password)
      @parameters['owner_password'] = owner_password
    end

    # Set the maximum amount of time (in seconds) for this job.
    # The default value is 30 seconds. Use a larger value (up to 120 seconds allowed) for large documents.
    #
    # @param timeout Timeout in seconds.
    def timeout=(timeout)
      @parameters['timeout'] = timeout
    end

    # Set a custom parameter. Do not use this method unless advised by SelectPdf.
    #
    # @param parameter_name Parameter name.
    # @param parameter_value Parameter value.
    def set_custom_parameter(parameter_name, parameter_value)
      @parameters[parameter_name] = parameter_value
    end
  end

  # Pdf To Text Conversion with SelectPdf Online API.
  #
  # Code Sample for PDF To Text
  #
  #  require 'selectpdf'
  #
  #  $stdout.sync = true
  #
  #  print "This is SelectPdf-#{SelectPdf::CLIENT_VERSION}\n"
  #
  #  test_url = 'https://selectpdf.com/demo/files/selectpdf.pdf'
  #  test_pdf = 'Input.pdf'
  #  local_file = 'Result.txt'
  #  api_key = 'Your API key here'
  #
  #  begin
  #    client = SelectPdf::PdfToTextClient.new(api_key)
  #
  #    # set parameters - see full list at https://selectpdf.com/pdf-to-text-api/
  #    client.start_page = 1 # start page (processing starts from here)
  #    client.end_page = 0 # end page (set 0 to process file til the end)
  #    client.output_format = SelectPdf::OutputFormat::TEXT # set output format (Text or HTML)
  #
  #    print "Starting pdf to text ...\n"
  #
  #    # convert local pdf to local text file
  #    client.text_from_file_to_file(test_pdf, local_file)
  #
  #    # extract text from local pdf to memory
  #    # text = client.text_from_file(test_pdf)
  #    # print text
  #
  #    # convert pdf from public url to local text file
  #    # client.text_from_url_to_file(test_url, local_file)
  #
  #    # extract text from pdf from public url to memory
  #    # text = client.text_from_url(test_url)
  #    # print text
  #
  #    print "Finished! Number of pages processed: #{client.number_of_pages}.\n"
  #
  #    # get API usage
  #    usage_client = SelectPdf::UsageClient.new(api_key)
  #    usage = usage_client.get_usage(false)
  #    print("Usage: #{usage}\n")
  #    print('Conversions remained this month: ', usage['available'], "\n")
  #  rescue SelectPdf::ApiException => e
  #    print("An error occurred: #{e}")
  #  end
  #
  # Code Sample for Search Pdf
  #
  #    require 'selectpdf'
  #
  #    $stdout.sync = true
  #    
  #    print "This is SelectPdf-#{SelectPdf::CLIENT_VERSION}\n"
  #    
  #    test_url = 'https://selectpdf.com/demo/files/selectpdf.pdf'
  #    test_pdf = 'Input.pdf'
  #    api_key = 'Your API key here'
  #    
  #    begin
  #      client = SelectPdf::PdfToTextClient.new(api_key)
  #    
  #      # set parameters - see full list at https://selectpdf.com/pdf-to-text-api/
  #      client.start_page = 1 # start page (processing starts from here)
  #      client.end_page = 0 # end page (set 0 to process file til the end)
  #      client.output_format = SelectPdf::OutputFormat::TEXT # set output format (Text or HTML)
  #    
  #      print "Starting search pdf ...\n"
  #    
  #      # search local pdf
  #      results = client.search_file(test_pdf, 'pdf')
  #    
  #      # search pdf from public url
  #      # results = client.search_url(test_url, 'pdf')
  #    
  #      print "Search results: #{results}.\nSearch results count: #{results.length}\n"
  #    
  #      print "Finished! Number of pages processed: #{client.number_of_pages}.\n"
  #    
  #      # get API usage
  #      usage_client = SelectPdf::UsageClient.new(api_key)
  #      usage = usage_client.get_usage(false)
  #      print("Usage: #{usage}\n")
  #      print('Conversions remained this month: ', usage['available'], "\n")
  #    rescue SelectPdf::ApiException => e
  #      print("An error occurred: #{e}")
  #    end
  #
  class PdfToTextClient < ApiClient
    # Construct the Pdf To Text Client.
    #
    # @param api_key API Key.
    # @param base_url Optional API base URL (for example https://api.example.com). Nil uses the global base URL, the SELECTPDF_API_BASE_URL environment variable or the default (https://selectpdf.com).
    def initialize(api_key, base_url = nil)
      super()
      self.api_endpoint_path = '/api2/pdftotext/'
      @parameters['key'] = api_key

      @file_idx = 0
      self.api_base_url = base_url unless base_url.nil?
    end

    # Get the text from the specified pdf.
    #
    # @param input_pdf Path to a local PDF file.
    # @return Extracted text.
    def text_from_file(input_pdf)
      @parameters['async'] = 'False'
      @parameters['action'] = 'Convert'
      @parameters.delete('url')

      @files = {}
      @files['inputPdf'] = input_pdf

      perform_post_as_multipart_formdata
    end

    # Get the text from the specified pdf and write it to the specified text file.
    #
    # @param input_pdf Path to a local PDF file.
    # @param output_file_path The output file where the resulted text will be written.
    def text_from_file_to_file(input_pdf, output_file_path)
      result = text_from_file(input_pdf)
      File.open(output_file_path, 'wb') do |file|
        file.write(result)
      end
    rescue ApiException
      FileUtils.rm(output_file_path) if File.exist?(output_file_path)
      raise
    end

    # Get the text from the specified pdf and write it to the specified stream.
    #
    # @param input_pdf Path to a local PDF file.
    # @param stream The output stream where the resulted PDF will be written.
    def text_from_file_to_stream(input_pdf, stream)
      result = text_from_file(input_pdf)
      stream.write(result)
    end

    # Get the text from the specified pdf with an asynchronous call.
    #
    # @param input_pdf Path to a local PDF file.
    # @return Extracted text.
    def text_from_file_async(input_pdf)
      @parameters['action'] = 'Convert'
      @parameters.delete('url')

      @files = {}
      @files['inputPdf'] = input_pdf

      job_id = start_async_job_multipart_form_data

      if job_id.nil? || job_id.empty?
        raise ApiException.new('An error occurred launching the asynchronous call.'), 'An error occurred launching the asynchronous call.'
      end

      no_pings = 0

      while no_pings < @async_calls_max_pings
        no_pings += 1

        # sleep for a few seconds before next ping
        sleep(@async_calls_ping_interval)

        async_job_client = AsyncJobClient.new(@parameters['key'], @job_id)
        async_job_client.api_endpoint = @api_async_endpoint

        result = async_job_client.result

        next if result.nil?

        copy_async_job_results(async_job_client)

        return result
      end

      raise ApiException.new('Asynchronous call did not finish in expected timeframe.'), 'Asynchronous call did not finish in expected timeframe.'
    end

    # Get the text from the specified pdf with an asynchronous call and write it to the specified text file.
    #
    # @param input_pdf Path to a local PDF file.
    # @param output_file_path The output file where the resulted text will be written.
    def text_from_file_to_file_async(input_pdf, output_file_path)
      result = text_from_file_async(input_pdf)
      File.open(output_file_path, 'wb') do |file|
        file.write(result)
      end
    rescue ApiException
      FileUtils.rm(output_file_path) if File.exist?(output_file_path)
      raise
    end

    # Get the text from the specified pdf with an asynchronous call and write it to the specified stream.
    #
    # @param input_pdf Path to a local PDF file.
    # @param stream The output stream where the resulted PDF will be written.
    def text_from_file_to_stream_async(input_pdf, stream)
      result = text_from_file_async(input_pdf)
      stream.write(result)
    end

    # Get the text from the specified pdf.
    #
    # @param url Address of the PDF file.
    # @return Extracted text.
    def text_from_url(url)
      if !url.downcase.start_with?('http://') && !url.downcase.start_with?('https://')
        raise ApiException.new('The supported protocols for the PDFs available online are http:// and https://.'),
              'The supported protocols for the PDFs available online are http:// and https://.'
      end

      if url.downcase.start_with?('http://localhost')
        raise ApiException.new('Cannot convert local urls via this method. Use getTextFromFile instead.'),
              'Cannot convert local urls via this method. Use text_from_file instead.'
      end

      @parameters['async'] = 'False'
      @parameters['action'] = 'Convert'

      @files = {}
      @parameters['url'] = url

      perform_post_as_multipart_formdata
    end

    # Get the text from the specified pdf and write it to the specified text file.
    #
    # @param url Address of the PDF file.
    # @param output_file_path The output file where the resulted text will be written.
    def text_from_url_to_file(url, output_file_path)
      result = text_from_url(url)
      File.open(output_file_path, 'wb') do |file|
        file.write(result)
      end
    rescue ApiException
      FileUtils.rm(output_file_path) if File.exist?(output_file_path)
      raise
    end

    # Get the text from the specified pdf and write it to the specified stream.
    #
    # @param url Address of the PDF file.
    # @param stream The output stream where the resulted PDF will be written.
    def text_from_url_to_stream(url, stream)
      result = text_from_url(url)
      stream.write(result)
    end

    # Get the text from the specified pdf with an asynchronous call.
    #
    # @param url Address of the PDF file.
    # @return Extracted text.
    def text_from_url_async(url)
      if !url.downcase.start_with?('http://') && !url.downcase.start_with?('https://')
        raise ApiException.new('The supported protocols for the PDFs available online are http:// and https://.'),
              'The supported protocols for the PDFs available online are http:// and https://.'
      end

      if url.downcase.start_with?('http://localhost')
        raise ApiException.new('Cannot convert local urls via this method. Use getTextFromFile instead.'),
              'Cannot convert local urls via this method. Use text_from_file_async instead.'
      end

      @parameters['action'] = 'Convert'

      @files = {}
      @parameters['url'] = url

      job_id = start_async_job_multipart_form_data

      if job_id.nil? || job_id.empty?
        raise ApiException.new('An error occurred launching the asynchronous call.'), 'An error occurred launching the asynchronous call.'
      end

      no_pings = 0

      while no_pings < @async_calls_max_pings
        no_pings += 1

        # sleep for a few seconds before next ping
        sleep(@async_calls_ping_interval)

        async_job_client = AsyncJobClient.new(@parameters['key'], @job_id)
        async_job_client.api_endpoint = @api_async_endpoint

        result = async_job_client.result

        next if result.nil?

        copy_async_job_results(async_job_client)

        return result
      end

      raise ApiException.new('Asynchronous call did not finish in expected timeframe.'),
            'Asynchronous call did not finish in expected timeframe.'
    end

    # Get the text from the specified pdf with an asynchronous call and write it to the specified text file.
    #
    # @param url Address of the PDF file.
    # @param output_file_path The output file where the resulted text will be written.
    def text_from_url_to_file_async(url, output_file_path)
      result = text_from_url_async(url)
      File.open(output_file_path, 'wb') do |file|
        file.write(result)
      end
    rescue ApiException
      FileUtils.rm(output_file_path) if File.exist?(output_file_path)
      raise
    end

    # Get the text from the specified pdf with an asynchronous call and write it to the specified stream.
    #
    # @param url Address of the PDF file.
    # @param stream The output stream where the resulted PDF will be written.
    def text_from_url_to_stream_async(url, stream)
      result = text_from_url_async(url)
      stream.write(result)
    end

    # Search for a specific text in a PDF document.
    # Pages that participate to this operation are specified by start_page and end_page methods.
    #
    # @param input_pdf Path to a local PDF file.
    # @param text_to_search Text to search.
    # @param case_sensitive If the search is case sensitive or not.
    # @param whole_words_only If the search works on whole words or not.
    # @return List with text positions in the current PDF document.
    def search_file(input_pdf, text_to_search, case_sensitive = false, whole_words_only = false)
      if text_to_search.nil? || text_to_search.empty?
        raise ApiException.new('Search text cannot be empty.'), 'Search text cannot be empty.'
      end

      @parameters['async'] = 'False'
      @parameters['action'] = 'Search'
      @parameters.delete('url')
      @parameters['search_text'] = text_to_search
      @parameters['case_sensitive'] = case_sensitive
      @parameters['whole_words_only'] = whole_words_only

      @files = {}
      @files['inputPdf'] = input_pdf

      @headers['Accept'] = 'text/json'

      result = perform_post_as_multipart_formdata
      return [] if result.nil? || result.empty?

      JSON.parse(result)
    end

    # Search for a specific text in a PDF document with an asynchronous call.
    # Pages that participate to this operation are specified by start_page and end_page methods.
    #
    # @param input_pdf Path to a local PDF file.
    # @param text_to_search Text to search.
    # @param case_sensitive If the search is case sensitive or not.
    # @param whole_words_only If the search works on whole words or not.
    # @return List with text positions in the current PDF document.
    def search_file_async(input_pdf, text_to_search, case_sensitive = false, whole_words_only = false)
      if text_to_search.nil? || text_to_search.empty?
        raise ApiException.new('Search text cannot be empty.'), 'Search text cannot be empty.'
      end

      @parameters['action'] = 'Search'
      @parameters.delete('url')
      @parameters['search_text'] = text_to_search
      @parameters['case_sensitive'] = case_sensitive
      @parameters['whole_words_only'] = whole_words_only

      @files = {}
      @files['inputPdf'] = input_pdf

      @headers['Accept'] = 'text/json'

      job_id = start_async_job_multipart_form_data

      if job_id.nil? || job_id.empty?
        raise ApiException.new('An error occurred launching the asynchronous call.'),
              'An error occurred launching the asynchronous call.'
      end

      no_pings = 0

      while no_pings < @async_calls_max_pings
        no_pings += 1

        # sleep for a few seconds before next ping
        sleep(@async_calls_ping_interval)

        async_job_client = AsyncJobClient.new(@parameters['key'], @job_id)
        async_job_client.api_endpoint = @api_async_endpoint

        result = async_job_client.result

        next if result.nil?

        copy_async_job_results(async_job_client)
        return [] if result.empty?

        return JSON.parse(result)
      end

      raise ApiException.new('Asynchronous call did not finish in expected timeframe.'),
            'Asynchronous call did not finish in expected timeframe.'
    end

    # Search for a specific text in a PDF document.
    # Pages that participate to this operation are specified by start_page and end_page methods.
    #
    # @param url Address of the PDF file.
    # @param text_to_search Text to search.
    # @param case_sensitive If the search is case sensitive or not.
    # @param whole_words_only If the search works on whole words or not.
    # @return List with text positions in the current PDF document.
    def search_url(url, text_to_search, case_sensitive = false, whole_words_only = false)
      if text_to_search.nil? || text_to_search.empty?
        raise ApiException.new('Search text cannot be empty.'), 'Search text cannot be empty.'
      end

      @parameters['async'] = 'False'
      @parameters['action'] = 'Search'
      @parameters['search_text'] = text_to_search
      @parameters['case_sensitive'] = case_sensitive
      @parameters['whole_words_only'] = whole_words_only

      @files = {}
      @parameters['url'] = url

      @headers['Accept'] = 'text/json'

      result = perform_post_as_multipart_formdata
      return [] if result.nil? || result.empty?

      JSON.parse(result)
    end

    # Search for a specific text in a PDF document with an asynchronous call.
    # Pages that participate to this operation are specified by start_page and end_page methods.
    #
    # @param url Address of the PDF file.
    # @param text_to_search Text to search.
    # @param case_sensitive If the search is case sensitive or not.
    # @param whole_words_only If the search works on whole words or not.
    # @return List with text positions in the current PDF document.
    def search_url_async(url, text_to_search, case_sensitive = false, whole_words_only = false)
      if text_to_search.nil? || text_to_search.empty?
        raise ApiException.new('Search text cannot be empty.'), 'Search text cannot be empty.'
      end

      @parameters['action'] = 'Search'
      @parameters['search_text'] = text_to_search
      @parameters['case_sensitive'] = case_sensitive
      @parameters['whole_words_only'] = whole_words_only

      @files = {}
      @parameters['url'] = url

      @headers['Accept'] = 'text/json'

      job_id = start_async_job_multipart_form_data

      if job_id.nil? || job_id.empty?
        raise ApiException.new('An error occurred launching the asynchronous call.'),
              'An error occurred launching the asynchronous call.'
      end

      no_pings = 0

      while no_pings < @async_calls_max_pings
        no_pings += 1

        # sleep for a few seconds before next ping
        sleep(@async_calls_ping_interval)

        async_job_client = AsyncJobClient.new(@parameters['key'], @job_id)
        async_job_client.api_endpoint = @api_async_endpoint

        result = async_job_client.result

        next if result.nil?

        copy_async_job_results(async_job_client)
        return [] if result.empty?

        return JSON.parse(result)
      end

      raise ApiException.new('Asynchronous call did not finish in expected timeframe.'),
            'Asynchronous call did not finish in expected timeframe.'
    end

    # Set Start Page number. Default value is 1 (first page of the document).
    #
    # @param start_page Start page number (1-based).
    def start_page=(start_page)
      @parameters['start_page'] = start_page
    end

    # Set End Page number. Default value is 0 (process till the last page of the document).
    #
    # @param end_page End page number (1-based).
    def end_page=(end_page)
      @parameters['end_page'] = end_page
    end

    # Set PDF user password.
    #
    # @param user_password PDF user password.
    def user_password=(user_password)
      @parameters['user_password'] = user_password
    end

    # Set the text layout. The default value is SelectPdf::TextLayout::ORIGINAL.
    #
    # @param text_layout The text layout. Possible values: Original, Reading. Use constants from SelectPdf::TextLayout class.
    def text_layout=(text_layout)
      unless [0, 1].include?(text_layout)
        raise ApiException.new('Allowed values for Text Layout: 0 (Original), 1 (Reading).'), 'Allowed values for Text Layout: 0 (Original), 1 (Reading).'
      end

      @parameters['text_layout'] = text_layout
    end

    # Set the output format. The default value is SelectPdf::OutputFormat::TEXT.
    #
    # @param output_format The output format. Possible values: Text, Html. Use constants from SelectPdf::OutputFormat class.
    def output_format=(output_format)
      unless [0, 1].include?(output_format)
        raise ApiException.new('Allowed values for Output Format: 0 (Text), 1 (Html).'), 'Allowed values for Output Format: 0 (Text), 1 (Html).'
      end

      @parameters['output_format'] = output_format
    end

    # Set the maximum amount of time (in seconds) for this job.
    # The default value is 30 seconds. Use a larger value (up to 120 seconds allowed) for large documents.
    #
    # @param timeout Timeout in seconds.
    def timeout=(timeout)
      @parameters['timeout'] = timeout
    end

    # Set a custom parameter. Do not use this method unless advised by SelectPdf.
    #
    # @param parameter_name Parameter name.
    # @param parameter_value Parameter value.
    def set_custom_parameter(parameter_name, parameter_value)
      @parameters[parameter_name] = parameter_value
    end
  end
end
